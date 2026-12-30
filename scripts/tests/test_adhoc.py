#!/usr/bin/env python3
"""Offline tests for ad hoc distribution. No real devices, keys, or network calls."""
import base64
import contextlib
import copy
import datetime
import io
import json
import os
import plistlib
import subprocess
import sys
import tempfile
import unittest
import urllib.parse
import zipfile
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))
import adhoc_bundle
import check_signed_ipa
import register_device as rd

UDID = "00008030-001A2B3C4D5E6F70"
LEGACY = "0123456789abcdef0123456789abcdef01234567"


def device(udid=UDID, status="ENABLED", name="SC Talk iPad", platform="IOS"):
    return {"type": "devices", "attributes": {
        "udid": udid, "status": status, "name": name,
        "platform": platform, "deviceClass": "IPAD",
    }}


class FakeClient:
    def __init__(self, devices=None):
        self.items = list(devices or [])
        self.posts = []

    def devices(self):
        return list(self.items)

    def request(self, method, path, body=None):
        self.posts.append((method, path, body))
        a = body["data"]["attributes"]
        self.items.append(device(a["udid"], name=a["name"]))
        return {}


def signed_fixture():
    app = "YAVVG58S3R.org.sc.aac"
    ent = {
        "application-identifier": app,
        "com.apple.developer.team-identifier": "YAVVG58S3R",
        "get-task-allow": False,
        "keychain-access-groups": [app],
    }
    profile = {
        "TeamIdentifier": ["YAVVG58S3R"],
        "ApplicationIdentifierPrefix": ["YAVVG58S3R"],
        "Entitlements": copy.deepcopy(ent),
    }
    info = {"CFBundleIdentifier": "org.sc.aac"}
    return ent, profile, info


class DeviceTests(unittest.TestCase):
    def test_valid_udids(self):
        self.assertEqual(rd.validate_udid(" " + UDID.lower() + " "), UDID)
        self.assertEqual(rd.validate_udid(LEGACY.upper()), LEGACY)

    def test_invalid_udids(self):
        for value in ("", UDID[:-1], UDID + "0", UDID.replace("-", ""),
                      LEGACY[:-1], "g" * 40, "00009030-001A2B3C4D5E6F70",
                      UDID + chr(10) + "INJECT=1"):
            with self.subTest(value=value), self.assertRaises(rd.DeviceError):
                rd.validate_udid(value)

    def test_names(self):
        self.assertEqual(rd.validate_name(""), "SC Talk iPad")
        with self.assertRaises(rd.DeviceError):
            rd.validate_name("bad" + chr(10) + "name")
        with self.assertRaises(rd.DeviceError):
            rd.validate_name("x" * 101)

    def test_register_new_and_existing(self):
        client = FakeClient()
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            devices = rd.register(client, UDID, "SC Talk iPad")
            rd.register(client, UDID.lower(), "Another name")
            rd.print_devices(devices + [device(LEGACY, name="Device " + LEGACY)])
        self.assertEqual(len(client.posts), 1)
        self.assertEqual(client.posts[0], ("POST", "/v1/devices", {"data": {
            "type": "devices",
            "attributes": {"name": "SC Talk iPad", "platform": "IOS", "udid": UDID},
        }}))
        self.assertNotIn(UDID.lower(), out.getvalue().lower())
        self.assertNotIn(LEGACY, out.getvalue())

    def test_disabled_device_is_not_reenabled(self):
        client = FakeClient([device(status="DISABLED")])
        with self.assertRaises(rd.DeviceError):
            rd.register(client, UDID, "SC Talk iPad")
        self.assertEqual(client.posts, [])

    def test_pagination_and_host_restriction(self):
        client = rd.Client("test-token")
        pages = [
            {"data": [device()], "links": {"next": rd.API + "/v1/devices?cursor=abc"}},
            {"data": [device(LEGACY)], "links": {}},
        ]
        with mock.patch.object(client, "request", side_effect=pages):
            self.assertEqual(len(client.devices()), 2)
        with self.assertRaises(rd.DeviceError):
            client.request("GET", "https://example.com/v1/devices")

    def test_list_only_main(self):
        client = FakeClient([device()])
        out = io.StringIO()
        with mock.patch.dict(os.environ, {}, clear=True), \
             mock.patch.object(rd, "make_jwt", return_value="token"), \
             mock.patch.object(rd, "Client", return_value=client), \
             contextlib.redirect_stdout(out):
            self.assertEqual(rd.main(["--require-enabled"]), 0)
        self.assertEqual(client.posts, [])
        self.assertNotIn(UDID, out.getvalue())

    def test_no_devices_fails_when_required(self):
        with mock.patch.dict(os.environ, {}, clear=True), \
             mock.patch.object(rd, "make_jwt", return_value="token"), \
             mock.patch.object(rd, "Client", return_value=FakeClient()), \
             contextlib.redirect_stdout(io.StringIO()), \
             contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(rd.main(["--require-enabled"]), 1)
            self.assertEqual(rd.main([]), 0)

    def test_jwt_signature(self):
        try:
            from cryptography.hazmat.primitives import hashes, serialization
            from cryptography.hazmat.primitives.asymmetric import ec, utils
        except ImportError:
            self.skipTest("cryptography is not installed; OpenSSL fallback tested separately")
        key = ec.generate_private_key(ec.SECP256R1())
        pem = key.private_bytes(serialization.Encoding.PEM,
                                serialization.PrivateFormat.PKCS8,
                                serialization.NoEncryption())
        env = {
            "ASC_KEY_ID": "TESTKEY123",
            "ASC_ISSUER_ID": "test-issuer",
            "ASC_KEY_P8_BASE64": base64.b64encode(pem).decode(),
            "TEAM_ID": "YAVVG58S3R",
            "PATH": os.environ.get("PATH", ""),
        }
        token = rd.make_jwt(env, now=1000)
        h, p, signature = token.split(".")

        def decode(s):
            return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))

        self.assertEqual(json.loads(decode(h)), {"alg": "ES256", "kid": "TESTKEY123", "typ": "JWT"})
        self.assertEqual(json.loads(decode(p)), {
            "iss": "test-issuer", "iat": 1000, "exp": 1600, "aud": "appstoreconnect-v1",
        })
        raw = decode(signature)
        self.assertEqual(len(raw), 64)
        der = utils.encode_dss_signature(int.from_bytes(raw[:32], "big"),
                                         int.from_bytes(raw[32:], "big"))
        key.public_key().verify(der, (h + "." + p).encode(), ec.ECDSA(hashes.SHA256()))
        env["TEAM_ID"] = "OTHER"
        with self.assertRaises(rd.DeviceError):
            rd.make_jwt(env)


class SigningTests(unittest.TestCase):
    def test_testflight_default_still_requires_app_store_profile(self):
        ent, profile, info = signed_fixture()
        check_signed_ipa.validate(ent, profile, info)
        profile["ProvisionedDevices"] = [UDID]
        with self.assertRaises(SystemExit):
            check_signed_ipa.validate(ent, profile, info)

    def test_adhoc_accepts_devices(self):
        ent, profile, info = signed_fixture()
        profile["ProvisionedDevices"] = [UDID]
        check_signed_ipa.validate(ent, profile, info, "adhoc", UDID.lower())
        del ent["get-task-allow"]
        check_signed_ipa.validate(ent, profile, info, "adhoc")

    def test_adhoc_rejects_wrong_profiles_and_debugging(self):
        ent, profile, info = signed_fixture()
        cases = []
        cases.append(copy.deepcopy(profile))
        for devices in ([], "bad", [""]):
            p = copy.deepcopy(profile)
            p["ProvisionedDevices"] = devices
            cases.append(p)
        base = copy.deepcopy(profile)
        base["ProvisionedDevices"] = [UDID]
        p = copy.deepcopy(base)
        p["ProvisionsAllDevices"] = True
        cases.append(p)
        p = copy.deepcopy(base)
        p["Entitlements"]["get-task-allow"] = True
        cases.append(p)
        p = copy.deepcopy(base)
        p["ExpirationDate"] = datetime.datetime(2000, 1, 1)
        cases.append(p)
        for p in cases:
            with self.subTest(profile=p), self.assertRaises(SystemExit):
                check_signed_ipa.validate(ent, p, info, "adhoc")
        debug = dict(ent, **{"get-task-allow": True})
        with self.assertRaises(SystemExit):
            check_signed_ipa.validate(debug, base, info, "adhoc")
        with self.assertRaises(SystemExit) as ctx:
            check_signed_ipa.validate(ent, base, info, "adhoc", LEGACY)
        self.assertNotIn(UDID, str(ctx.exception))
        self.assertNotIn(LEGACY, str(ctx.exception))


class BundleTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = Path(self.tmp.name)
        self.ipa = self.dir / "export.ipa"
        self.info = {
            "CFBundleIdentifier": "org.sc.aac",
            "CFBundleShortVersionString": "0.1.0",
            "CFBundleVersion": "10001",
        }
        # Use the project's current version so a later version bump keeps tests valid.
        import re
        self.version = re.search(r'^\s+MARKETING_VERSION:\s*"([^"]+)"',
                                 (ROOT / "project.yml").read_text(), re.M).group(1)
        self.info["CFBundleShortVersionString"] = self.version
        self.write_ipa()

    def write_ipa(self):
        with zipfile.ZipFile(self.ipa, "w") as z:
            z.writestr("Payload/SCTalk.app/Info.plist", plistlib.dumps(self.info, fmt=plistlib.FMT_BINARY))

    def test_bundle(self):
        base = adhoc_bundle.release_base("alexzavadil/aac-ipad-app", "10001")
        out = self.dir / "ota"
        link = adhoc_bundle.make_bundle(self.ipa, out, base, "10001")
        manifest = plistlib.loads((out / "manifest.plist").read_bytes())
        item = manifest["items"][0]
        self.assertEqual(item["metadata"], {
            "bundle-identifier": "org.sc.aac",
            "bundle-version": self.version,
            "kind": "software",
            "title": "SC Talk",
        })
        self.assertEqual(item["assets"], [{"kind": "software-package", "url": base + "/SCTalk.ipa"}])
        self.assertTrue(link.startswith("itms-services://?action=download-manifest&url="))
        query = urllib.parse.parse_qs(urllib.parse.urlsplit(link).query)
        self.assertEqual(query["url"], [base + "/manifest.plist"])
        self.assertEqual((out / "SCTalk.ipa").read_bytes(), self.ipa.read_bytes())
        self.assertIn("itms-services://", (out / "index.html").read_text())
        adhoc_bundle.make_bundle(out / "SCTalk.ipa", out, "https://example.com/app", "10001")
        self.assertEqual((out / "SCTalk.ipa").read_bytes(), self.ipa.read_bytes())

    def test_create_command_expands_ipa_glob(self):
        out = self.dir / "cli-ota"
        result = subprocess.run(
            [sys.executable, str(ROOT / "scripts/adhoc_bundle.py"), "create",
             "--ipa", str(self.dir / "*.ipa"), "--output", str(out),
             "--build", "10001", "--repository", "alexzavadil/aac-ipad-app"],
            capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((out / "SCTalk.ipa").read_bytes(), self.ipa.read_bytes())
        self.assertTrue((out / "manifest.plist").is_file())
        self.assertTrue((out / "install-link.txt").is_file())

    def test_rejects_mismatches_and_http(self):
        with self.assertRaises(SystemExit):
            adhoc_bundle.make_bundle(self.ipa, self.dir / "a", "http://example.com", "10001")
        with self.assertRaises(SystemExit):
            adhoc_bundle.make_bundle(self.ipa, self.dir / "a", "https://example.com", "10002")
        self.info["CFBundleIdentifier"] = "other.app"
        self.write_ipa()
        with self.assertRaises(SystemExit):
            adhoc_bundle.make_bundle(self.ipa, self.dir / "a", "https://example.com", "10001")

    def test_publish_prerelease(self):
        repo = "alexzavadil/aac-ipad-app"
        out = self.dir / "ota"
        base = adhoc_bundle.release_base(repo, "10001")
        adhoc_bundle.make_bundle(self.ipa, out, base, "10001")
        release = {
            "html_url": "https://github.com/" + repo + "/releases/tag/adhoc-10001",
            "assets": [{"name": n, "browser_download_url": base + "/" + n} for n in adhoc_bundle.ASSETS],
        }
        env = {"GITHUB_REF": "refs/heads/main", "GITHUB_EVENT_NAME": "workflow_dispatch",
               "GITHUB_SHA": "a" * 40}
        with mock.patch.dict(os.environ, env, clear=True), \
             mock.patch.object(adhoc_bundle, "gh", side_effect=["", "", json.dumps(release)]) as gh, \
             contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(adhoc_bundle.publish(out, repo, "10001"), release["html_url"])
        create = gh.call_args_list[0].args
        self.assertIn("--draft", create)
        self.assertIn("--prerelease", create)
        self.assertIn("--draft=false", gh.call_args_list[1].args)
        env["GITHUB_REF"] = "refs/heads/other"
        with mock.patch.dict(os.environ, env, clear=True), \
             mock.patch.object(adhoc_bundle, "gh") as gh, self.assertRaises(SystemExit):
            adhoc_bundle.publish(out, repo, "10001")
        gh.assert_not_called()

    def test_redacted_command_preserves_exit_status(self):
        command = [sys.executable, "-c",
                   "import sys; print(sys.argv[1]); print(sys.argv[2], file=sys.stderr); sys.exit(7)",
                   UDID, LEGACY]
        result = subprocess.run(
            [sys.executable, str(ROOT / "scripts/adhoc_bundle.py"), "redact", "--", *command],
            capture_output=True, text=True)
        self.assertEqual(result.returncode, 7)
        self.assertNotIn(UDID, result.stdout + result.stderr)
        self.assertNotIn(LEGACY, result.stdout + result.stderr)
        self.assertIn("[UDID redacted]", result.stdout)


if __name__ == "__main__":
    unittest.main()
