#!/usr/bin/env python3
"""Verify a locally exported, distribution-signed IPA before uploading."""
import fnmatch
import glob
import os
import plistlib
import subprocess
import sys
import tempfile
from pathlib import Path

TEAM = "YAVVG58S3R"
BUNDLE = "org.sc.aac"
ALLOWED = {
    "application-identifier",
    "com.apple.developer.team-identifier",
    "keychain-access-groups",
    "get-task-allow",
    "beta-reports-active",
}


def check(condition, message):
    if not condition:
        sys.exit(f"Signing check failed: {message}")


def validate(entitlements, profile, info):
    check(info.get("CFBundleIdentifier") == BUNDLE, "unexpected bundle identifier")
    check(profile.get("TeamIdentifier") == [TEAM], "provisioning profile belongs to another team")
    check("ProvisionedDevices" not in profile and not profile.get("ProvisionsAllDevices", False),
          "provisioning profile is not an App Store distribution profile")
    allowed = profile.get("Entitlements", {})
    prefixes = profile.get("ApplicationIdentifierPrefix", [])
    app_id = entitlements.get("application-identifier", "")
    check(any(app_id == f"{prefix}.{BUNDLE}" for prefix in prefixes),
          "application identifier is missing or incorrect")
    check(entitlements.get("com.apple.developer.team-identifier") == TEAM,
          "team identifier entitlement is missing or incorrect")
    check(entitlements.get("get-task-allow", False) is False, "debugging entitlement is enabled")
    unexpected = set(entitlements) - ALLOWED
    check(not unexpected, "unexpected entitlements: " + ", ".join(sorted(unexpected)))
    check(fnmatch.fnmatchcase(app_id, allowed.get("application-identifier", "")),
          "application identifier is not allowed by the provisioning profile")

    # The default Keychain group is the application identifier. Any explicit group
    # must also belong to this app and be allowed by the provisioning profile.
    groups = entitlements.get("keychain-access-groups", [])
    profile_groups = allowed.get("keychain-access-groups", [])
    for group in groups:
        check(group == app_id, "unexpected Keychain access group")
        check(any(fnmatch.fnmatchcase(group, pattern) for pattern in profile_groups),
              "Keychain access group is not allowed by the provisioning profile")


def main():
    pattern, build = sys.argv[1], sys.argv[2]
    ipas = glob.glob(pattern)
    check(len(ipas) == 1, f"expected one IPA, found {len(ipas)}")
    with tempfile.TemporaryDirectory(dir=os.environ.get("RUNNER_TEMP")) as td:
        # ditto preserves the bundle's permissions and symbolic links.
        subprocess.run(["ditto", "-x", "-k", ipas[0], td], check=True)
        apps = list((Path(td) / "Payload").glob("*.app"))
        check(len(apps) == 1, "expected one app in the IPA")
        app = apps[0]
        subprocess.run(["codesign", "--verify", "--deep", "--strict", str(app)], check=True)
        details = subprocess.run(["codesign", "-d", "--verbose=2", str(app)],
                                 check=True, capture_output=True, text=True).stderr
        check(f"TeamIdentifier={TEAM}" in details.splitlines(), "signature belongs to another team")
        check("Authority=Apple Distribution:" in details or "Authority=iPhone Distribution:" in details,
              "app is not signed with an Apple distribution certificate")

        ent_data = subprocess.run(
            ["codesign", "-d", "--entitlements", "-", "--xml", str(app)],
            check=True, capture_output=True).stdout
        check(bool(ent_data.strip()), "signed app has no entitlements")
        entitlements = plistlib.loads(ent_data)
        profile_path = app / "embedded.mobileprovision"
        check(profile_path.is_file(), "embedded provisioning profile is missing")
        profile = plistlib.loads(subprocess.run(
            ["security", "cms", "-D", "-i", str(profile_path)],
            check=True, capture_output=True).stdout)
        with open(app / "Info.plist", "rb") as f:
            info = plistlib.load(f)
        validate(entitlements, profile, info)
        subprocess.run([
            sys.executable, str(Path(__file__).with_name("check_release.py")),
            "--app", str(app), "--build", build,
        ], check=True)
        print("Signed IPA verified. Entitlements: " + ", ".join(sorted(entitlements)))


if __name__ == "__main__":
    main()
