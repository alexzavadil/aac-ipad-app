#!/usr/bin/env python3
"""Check release metadata and, optionally, a built app bundle. No signing needed."""
import argparse
import glob
import plistlib
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def check(condition, message):
    if not condition:
        sys.exit(f"Release check failed: {message}")


def load(path):
    with open(path, "rb") as f:
        return plistlib.load(f)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--app", help="built .app bundle to check")
    parser.add_argument("--build", help="expected CFBundleVersion")
    parser.add_argument("--version", help="expected CFBundleShortVersionString")
    args = parser.parse_args()

    icon = (ROOT / "Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png").read_bytes()
    check(icon[:8] == b"\x89PNG\r\n\x1a\n", "app icon is not a PNG")
    width, height, depth, color = struct.unpack(">IIBB", icon[16:26])
    check((width, height) == (1024, 1024), "app icon must be 1024x1024")
    check(color in (0, 2, 3), "app icon must not have an alpha channel")
    pos = 8
    while pos + 8 <= len(icon):
        size = struct.unpack(">I", icon[pos:pos + 4])[0]
        kind = icon[pos + 4:pos + 8]
        check(kind != b"tRNS", "app icon must not contain transparency")
        pos += 12 + size

    privacy = load(ROOT / "Resources/PrivacyInfo.xcprivacy")
    check(privacy.get("NSPrivacyTracking") is False, "tracking must be false")
    check(privacy.get("NSPrivacyTrackingDomains") == [], "tracking domains must be empty")
    check(privacy.get("NSPrivacyCollectedDataTypes") == [], "collected data must be empty")
    expected = [{
        "NSPrivacyAccessedAPIType": "NSPrivacyAccessedAPICategoryUserDefaults",
        "NSPrivacyAccessedAPITypeReasons": ["CA92.1"],
    }]
    check(privacy.get("NSPrivacyAccessedAPITypes") == expected, "unexpected required-reason API declarations")

    if args.app:
        apps = sorted(glob.glob(args.app))
        check(len(apps) == 1, f"expected one app bundle matching {args.app}, found {len(apps)}")
        app = Path(apps[0])
        info = load(app / "Info.plist")
        check(info.get("CFBundleIdentifier") == "org.sc.aac", "unexpected bundle identifier")
        check(info.get("CFBundleDisplayName") == "SC Talk", "unexpected display name")
        version = info.get("CFBundleShortVersionString", "")
        build = info.get("CFBundleVersion", "")
        check(re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version) is not None, f"unexpected version {version!r}")
        check(re.fullmatch(r"[0-9]+", build) is not None, f"unexpected build {build!r}")
        if args.version:
            check(version == args.version, f"version is {version}, expected {args.version}")
        else:
            # Default to the marketing version declared in project.yml.
            m = re.search(r'^\s+MARKETING_VERSION:\s*"([^"]+)"', (ROOT / "project.yml").read_text(), re.M)
            check(m is not None and version == m.group(1), f"version {version} does not match project.yml")
        if args.build:
            check(build == args.build, f"build is {build}, expected {args.build}")
        check(info.get("ITSAppUsesNonExemptEncryption") is False, "encryption declaration missing or not false")
        check(info.get("CFBundleLocalizations") == ["en", "en-AU"], "unexpected localizations")
        check("UILaunchScreen" in info, "launch screen missing")
        orientations = {
            "UIInterfaceOrientationPortrait",
            "UIInterfaceOrientationPortraitUpsideDown",
            "UIInterfaceOrientationLandscapeLeft",
            "UIInterfaceOrientationLandscapeRight",
        }
        check(set(info.get("UISupportedInterfaceOrientations~ipad", [])) == orientations,
              "iPad must support all four orientations")
        bundled = app / "PrivacyInfo.xcprivacy"
        check(bundled.is_file(), "PrivacyInfo.xcprivacy is not in the app bundle")
        check(load(bundled) == privacy, "bundled privacy manifest differs from source")
        print(f"Checked {app.name}: version {version}, build {build}")
    print("Release checks passed")


if __name__ == "__main__":
    main()
