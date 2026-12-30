#!/usr/bin/env python3
"""Register an iOS/iPadOS device with App Store Connect and list devices safely.

Without UDID input this only lists devices. UDIDs are read from the
SC_TALK_DEVICE_UDID environment variable so they do not appear in command lines.
"""
import argparse
import base64
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://api.appstoreconnect.apple.com"
TEAM = "YAVVG58S3R"
DEFAULT_NAME = "SC Talk iPad"
MODERN = re.compile(r"00008[0-9A-Fa-f]{3}-[0-9A-Fa-f]{16}")
LEGACY = re.compile(r"[0-9A-Fa-f]{40}")
ANY_UDID = re.compile(
    r"(?<![0-9A-Fa-f])(?:[0-9A-Fa-f]{8}-[0-9A-Fa-f]{16}|[0-9A-Fa-f]{40})(?![0-9A-Fa-f])"
)


class DeviceError(Exception):
    pass


class APIError(DeviceError):
    def __init__(self, status, method):
        self.status = status
        super().__init__(f"App Store Connect API {method} request failed with HTTP {status}.")


def mask(value):
    if value and os.environ.get("GITHUB_ACTIONS") == "true":
        escaped = value.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
        print("::add-mask::" + escaped, flush=True)


def redact(text):
    return ANY_UDID.sub("[UDID redacted]", text)


def validate_udid(value):
    value = value.strip()
    if MODERN.fullmatch(value):
        # Apple displays modern UDIDs in upper case.
        return value.upper()
    if LEGACY.fullmatch(value):
        return value.lower()
    raise DeviceError(
        "Invalid UDID. Expected 00008xxx-xxxxxxxxxxxxxxxx (25 characters, including the dash) "
        "or 40 hexadecimal characters."
    )


def validate_name(value):
    value = value.strip() or DEFAULT_NAME
    if len(value) > 100 or any(ord(c) < 32 or ord(c) == 127 for c in value):
        raise DeviceError("Device name must be at most 100 characters and contain no control characters.")
    return value


def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def der_to_raw(der):
    """Convert an OpenSSL DER ECDSA signature to the 64-byte JWT ES256 form."""
    def read_item(data, pos, tag):
        if pos + 2 > len(data) or data[pos] != tag:
            raise DeviceError("Unexpected ECDSA signature encoding.")
        length = data[pos + 1]
        start = pos + 2
        if length & 0x80:
            count = length & 0x7F
            if count == 0 or count > 2 or start + count > len(data):
                raise DeviceError("Unexpected ECDSA signature length.")
            length = int.from_bytes(data[start:start + count], "big")
            start += count
        end = start + length
        if end > len(data):
            raise DeviceError("Truncated ECDSA signature.")
        return data[start:end], end

    body, end = read_item(der, 0, 0x30)
    if end != len(der):
        raise DeviceError("Unexpected trailing ECDSA signature data.")
    r, pos = read_item(body, 0, 0x02)
    s, end = read_item(body, pos, 0x02)
    if end != len(body):
        raise DeviceError("Unexpected ECDSA signature data.")
    try:
        return int.from_bytes(r, "big").to_bytes(32, "big") + int.from_bytes(s, "big").to_bytes(32, "big")
    except OverflowError:
        raise DeviceError("Invalid ECDSA signature.") from None


def make_jwt(env=None, now=None):
    env = os.environ if env is None else env
    for name in ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8_BASE64", "TEAM_ID"):
        if not env.get(name):
            raise DeviceError(f"Missing environment variable: {name}")
    if env["TEAM_ID"] != TEAM:
        raise DeviceError("TEAM_ID does not match the Southern Cross Community Church team.")
    try:
        key = base64.b64decode("".join(env["ASC_KEY_P8_BASE64"].split()), validate=True)
        text = key.decode("ascii").strip()
    except Exception:
        raise DeviceError("ASC_KEY_P8_BASE64 is not valid base64-encoded key data.") from None
    if not (text.startswith("-----BEGIN PRIVATE KEY-----") and text.endswith("-----END PRIVATE KEY-----")):
        raise DeviceError("ASC_KEY_P8_BASE64 does not contain a .p8 private key.")

    issued = int(time.time() if now is None else now)
    header = {"alg": "ES256", "kid": env["ASC_KEY_ID"], "typ": "JWT"}
    payload = {"iss": env["ASC_ISSUER_ID"], "iat": issued, "exp": issued + 600, "aud": "appstoreconnect-v1"}
    signing_input = (
        b64url(json.dumps(header, separators=(",", ":")).encode()) + "." +
        b64url(json.dumps(payload, separators=(",", ":")).encode())
    )
    with tempfile.TemporaryDirectory(dir=env.get("RUNNER_TEMP") or None) as td:
        path = Path(td) / "AuthKey.p8"
        fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "wb") as f:
            f.write(key)
        try:
            result = subprocess.run(
                ["openssl", "dgst", "-sha256", "-sign", str(path)],
                input=signing_input.encode("ascii"), capture_output=True, check=True,
            )
        except (OSError, subprocess.CalledProcessError):
            raise DeviceError("Could not sign the App Store Connect token with OpenSSL.") from None
    token = signing_input + "." + b64url(der_to_raw(result.stdout))
    mask(token)
    return token


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        # Never forward the bearer token to another location.
        return None


class Client:
    def __init__(self, token):
        self.token = token
        self.opener = urllib.request.build_opener(NoRedirect())

    def request(self, method, path, body=None):
        url = path if path.startswith("http") else API + path
        parsed = urllib.parse.urlsplit(url)
        if parsed.scheme != "https" or parsed.netloc != "api.appstoreconnect.apple.com":
            raise DeviceError("Refusing to send App Store Connect credentials to an unexpected URL.")
        data = None if body is None else json.dumps(body).encode("utf-8")
        req = urllib.request.Request(url, data=data, method=method, headers={
            "Authorization": "Bearer " + self.token,
            "Content-Type": "application/json",
            "Accept": "application/json",
        })
        try:
            with self.opener.open(req, timeout=30) as response:
                return json.load(response)
        except urllib.error.HTTPError as e:
            # Apple error details can echo the submitted UDID; do not print them.
            raise APIError(e.code, method) from None
        except (urllib.error.URLError, TimeoutError, OSError, ValueError):
            raise DeviceError(f"App Store Connect API {method} request could not be completed.") from None

    def devices(self):
        path = "/v1/devices?limit=200"
        devices = []
        seen = set()
        while path:
            if path in seen:
                raise DeviceError("App Store Connect returned a repeated pagination link.")
            seen.add(path)
            page = self.request("GET", path)
            for device in page.get("data", []):
                mask(device.get("attributes", {}).get("udid", ""))
                devices.append(device)
            path = (page.get("links") or {}).get("next")
        return devices


def find_device(devices, udid):
    for device in devices:
        if device.get("attributes", {}).get("udid", "").lower() == udid.lower():
            return device
    return None


def register(client, udid, name):
    devices = client.devices()
    existing = find_device(devices, udid)
    if existing is not None:
        status = existing.get("attributes", {}).get("status")
        if status != "ENABLED":
            raise DeviceError(
                "This device is already registered but is not enabled. "
                "Re-enable it in the Apple developer account before building."
            )
        print("Device is already registered and enabled; no change made.")
        return devices
    body = {"data": {"type": "devices", "attributes": {
        "name": name, "platform": "IOS", "udid": udid,
    }}}
    try:
        client.request("POST", "/v1/devices", body)
        print("Device registered.")
    except APIError as e:
        if e.status != 409:
            raise
        # A concurrent registration may have created it.
        devices = client.devices()
        existing = find_device(devices, udid)
        if existing is None or existing.get("attributes", {}).get("status") != "ENABLED":
            raise
        print("Device is already registered and enabled; no change made.")
        return devices
    devices = client.devices()
    existing = find_device(devices, udid)
    if existing is None or existing.get("attributes", {}).get("status") != "ENABLED":
        raise DeviceError("Apple did not return the newly registered device as enabled. Start a new run to check.")
    return devices


def enabled_ios(devices):
    return [d for d in devices
            if d.get("attributes", {}).get("platform") == "IOS"
            and d.get("attributes", {}).get("status") == "ENABLED"]


def print_devices(devices):
    print(f"Registered devices: {len(devices)}")
    for index, device in enumerate(devices, 1):
        a = device.get("attributes", {})
        name = redact(str(a.get("name", "")))
        name = "".join(c if ord(c) >= 32 and ord(c) != 127 else " " for c in name)
        print(f"{index}. {name} | {a.get('platform', '')} | {a.get('deviceClass', '')} | "
              f"{a.get('status', '')} | UDID hidden")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--validate-only", action="store_true",
                        help="validate input without contacting Apple")
    parser.add_argument("--require-enabled", action="store_true",
                        help="fail if no enabled iOS/iPadOS device is registered")
    args = parser.parse_args(argv)
    try:
        raw = os.environ.get("SC_TALK_DEVICE_UDID", "")
        raw_name = os.environ.get("SC_TALK_DEVICE_NAME", "")
        if raw.strip():
            mask(raw.strip())
        if raw and raw != raw.strip():
            mask(raw)
        udid = validate_udid(raw) if raw.strip() else ""
        name = validate_name(raw_name)
        if raw_name.strip() and not udid:
            raise DeviceError("A device name was supplied without a UDID.")
        if udid:
            mask(udid)
            mask(udid.lower())
            mask(udid.upper())
        if args.validate_only:
            print("Device input is valid." if udid else "No new device input; existing devices will be used.")
            return 0
        client = Client(make_jwt())
        devices = register(client, udid, name) if udid else client.devices()
        print_devices(devices)
        if args.require_enabled and not enabled_ios(devices):
            raise DeviceError("No enabled iOS/iPadOS device is registered. Register an iPad before exporting an ad hoc build.")
        return 0
    except DeviceError as e:
        print(f"Device registration failed: {redact(str(e))}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
