#!/usr/bin/env python3
"""Check release metadata and, optionally, a built app bundle. No signing needed."""
import argparse
import glob
import json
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


def check_localisations(app=None):
    """Ensure every catalog key has English text and a matching embedded default."""
    catalog = json.loads((ROOT / "Resources/Localizable.xcstrings").read_text(encoding="utf-8"))
    check(catalog.get("sourceLanguage") == "en", "unexpected localisation source language")
    source = (ROOT / "App/AppText.swift").read_text(encoding="utf-8")
    keys = dict(re.findall(r'^\s*case (\w+) = "([^"]+)"$', source, re.M))
    defaults = {
        name: json.loads(value)
        for name, value in re.findall(r'^\s*case \.(\w+): return ("(?:[^"\\]|\\.)*")$', source, re.M)
    }
    strings = catalog.get("strings", {})
    check(set(keys.values()) == set(strings), "AppText and Localizable.xcstrings contain different keys")
    check(set(defaults) == set(keys), "an AppText key has no embedded default")

    tables = {}
    if app is not None:
        for language in ("en", "en-AU"):
            path = app / f"{language}.lproj" / "Localizable.strings"
            check(path.is_file(), f"built app is missing {language} localisation")
            tables[language] = load(path)

    for name, key in keys.items():
        localizations = strings[key].get("localizations", {})
        for language in ("en", "en-AU"):
            unit = localizations.get(language, {}).get("stringUnit", {})
            value = unit.get("value", "")
            check(unit.get("state") == "translated" and isinstance(value, str) and value.strip(),
                  f"missing {language} text for {key}")
            check(value != key and "messageBar." not in value,
                  f"raw localisation key stored as text for {key}")
            check(value == defaults[name], f"embedded default differs from {language} text for {key}")
            if app is not None:
                check(tables[language].get(key) == value,
                      f"built app has missing or incorrect {language} text for {key}")

    # Prevent reintroducing direct lookups that display the key when it is missing.
    prefixes = {key.split(".")[0] for key in strings} | {"messageBar", "error"}
    for directory in ("App", "Models", "Services"):
        for path in sorted((ROOT / directory).rglob("*.swift")):
            if path.name == "AppText.swift":
                continue
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                location = f"{path.relative_to(ROOT)}:{number}"
                check(not re.search(
                    r"String\(\s*localized:|NSLocalizedString\(|LocalizedStringKey\(|LocalizedStringResource\(", line),
                    f"{location}: use AppText so a missing translation cannot show a raw key")
                for literal in re.findall(r'"([A-Za-z][A-Za-z0-9]*(?:\.[A-Za-z0-9]+)+)"', line):
                    if literal in strings or literal.split(".")[0] in prefixes:
                        if ("systemName:" in line or "systemImage:" in line) and literal not in strings:
                            continue
                        if literal.startswith("org.sc."):
                            continue
                        check(False, f"{location}: raw localisation key {literal}; use AppText")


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

    check_localisations()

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
        check_localisations(app)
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
