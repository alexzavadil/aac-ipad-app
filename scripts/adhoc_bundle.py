#!/usr/bin/env python3
"""Create and publish an over-the-air install bundle from a verified ad hoc IPA."""
import argparse
import glob
import html
import json
import os
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ("SCTalk.ipa", "manifest.plist", "index.html", "install-link.txt")


def fail(message):
    raise SystemExit(f"OTA bundle failed: {message}")


def release_tag(build):
    if not re.fullmatch(r"[0-9]+", str(build)):
        fail("invalid build number")
    return f"adhoc-{build}"


def release_base(repository, build):
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repository):
        fail("invalid GitHub repository")
    return f"https://github.com/{repository}/releases/download/{release_tag(build)}"


def make_bundle(ipa, output, base_url, build):
    release_tag(build)
    base_url = base_url.rstrip("/")
    parsed = urllib.parse.urlsplit(base_url)
    if (parsed.scheme != "https" or not parsed.hostname or parsed.username or parsed.password
            or parsed.query or parsed.fragment):
        fail("base URL must be an HTTPS URL without credentials, query, or fragment")
    match = re.search(r'^\s+MARKETING_VERSION:\s*"([^"]+)"',
                      (ROOT / "project.yml").read_text(), re.M)
    if not match:
        fail("MARKETING_VERSION is missing from project.yml")
    version = match.group(1)
    with zipfile.ZipFile(ipa) as z:
        info = plistlib.loads(z.read("Payload/SCTalk.app/Info.plist"))
    if info.get("CFBundleIdentifier") != "org.sc.aac":
        fail("unexpected bundle identifier")
    if info.get("CFBundleShortVersionString") != version:
        fail("IPA version does not match MARKETING_VERSION")
    if info.get("CFBundleVersion") != str(build):
        fail("IPA build number does not match")

    manifest = {"items": [{
        "assets": [{"kind": "software-package", "url": base_url + "/SCTalk.ipa"}],
        "metadata": {
            "bundle-identifier": "org.sc.aac",
            "bundle-version": version,
            "kind": "software",
            "title": "SC Talk",
        },
    }]}
    link = ("itms-services://?action=download-manifest&url="
            + urllib.parse.quote(base_url + "/manifest.plist", safe=""))

    output = Path(output)
    output.mkdir(parents=True, exist_ok=True)
    destination = output / "SCTalk.ipa"
    if Path(ipa).resolve() != destination.resolve():
        shutil.copyfile(ipa, destination)
    with open(output / "manifest.plist", "wb") as f:
        plistlib.dump(manifest, f, fmt=plistlib.FMT_XML, sort_keys=False)
    page = (
        '<!doctype html>\n'
        '<html lang="en-AU">\n<head>\n<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
        '<title>Install SC Talk</title>\n</head>\n<body>\n'
        f'<h1>SC Talk {html.escape(version)} ({html.escape(str(build))})</h1>\n'
        '<p>Open this page in Safari on the registered iPad.</p>\n'
        f'<p><a href="{html.escape(link, quote=True)}">Install SC Talk</a></p>\n'
        '<p>SC Talk is free. This test build installs only on devices registered for it.</p>\n'
        '</body>\n</html>\n'
    )
    (output / "index.html").write_text(page, encoding="utf-8")
    (output / "install-link.txt").write_text(link + "\n", encoding="utf-8")
    return link


def gh(*args):
    try:
        return subprocess.run(["gh", *args], check=True, capture_output=True, text=True).stdout
    except subprocess.CalledProcessError as e:
        if e.stderr:
            print(e.stderr, file=sys.stderr)
        fail("GitHub release command failed")


def release_notes(build, link):
    fence = chr(96) * 3
    return (
        f"SC Talk ad hoc test build {build}. A free test build for registered iPads.\n\n"
        "Open this link in Safari on the registered iPad, then tap **Install**. "
        "You can send the link to the iPad as a tappable link.\n\n"
        f"{fence}text\n{link}\n{fence}\n\n"
        "This workflow does not upload anything to App Store Connect or the App Store.\n"
    )


def publish(directory, repository, build):
    env = os.environ
    if env.get("GITHUB_REF") != "refs/heads/main" or env.get("GITHUB_EVENT_NAME") != "workflow_dispatch":
        fail("prereleases can only be published by a manual run on main")
    sha = env.get("GITHUB_SHA")
    if not sha:
        fail("missing GitHub commit")
    directory = Path(directory)
    link = (directory / "install-link.txt").read_text(encoding="utf-8").strip()
    tag = release_tag(build)
    with tempfile.TemporaryDirectory(dir=env.get("RUNNER_TEMP") or None) as td:
        notes = Path(td) / "notes.md"
        notes.write_text(release_notes(build, link), encoding="utf-8")
        # Keep the release a draft until every asset is uploaded.
        gh("release", "create", tag, "--repo", repository,
           "--target", sha, "--title", f"SC Talk ad hoc build {build}",
           "--notes-file", str(notes), "--draft", "--prerelease", "--latest=false",
           *[str(directory / name) for name in ASSETS])
    gh("release", "edit", tag, "--repo", repository, "--draft=false",
       "--prerelease", "--latest=false")
    data = json.loads(gh("api", f"repos/{repository}/releases/tags/{tag}"))
    assets = {a["name"]: a.get("browser_download_url") for a in data.get("assets", [])}
    for name in ASSETS:
        if assets.get(name) != release_base(repository, build) + "/" + name:
            fail(f"published URL for {name} does not match the generated install bundle")
    print(f"Published prerelease: {data['html_url']}")
    return data["html_url"]


def probe(url):
    class Recorder(urllib.request.HTTPRedirectHandler):
        def __init__(self):
            self.count = 0

        def redirect_request(self, req, fp, code, msg, headers, newurl):
            if urllib.parse.urlsplit(newurl).scheme != "https":
                fail("download redirected to a non-HTTPS URL")
            self.count += 1
            return super().redirect_request(req, fp, code, msg, headers, newurl)

    recorder = Recorder()
    name = urllib.parse.urlsplit(url).path.rsplit("/", 1)[-1]
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "SC-Talk-adhoc"})
        with urllib.request.build_opener(recorder).open(req, timeout=60) as response:
            response.read(1)
            print(f"{name}: HTTP {response.status}, redirects: {recorder.count}, "
                  f"content type: {response.headers.get('Content-Type', '')}")
    except (urllib.error.URLError, TimeoutError, OSError):
        print(f"::warning::Could not download {name} anonymously.")


def summary(directory, build, published_url=""):
    link = (Path(directory) / "install-link.txt").read_text(encoding="utf-8").strip()
    fence = chr(96) * 3
    lines = [f"## SC Talk ad hoc build {build}", ""]
    if published_url:
        lines += [f"[GitHub prerelease]({published_url})", "",
                  "Install link for the registered iPad:", ""]
    else:
        lines += ["Artifact only: this build was not published. "
                  "Generate a new manifest for the host you choose.", "",
                  "Generated link (not hosted):", ""]
    lines += [
        fence + "text", link, fence, "",
        "The files are also saved as an artifact of this workflow run.",
        "If installation fails, see docs/ci/README.md for alternative hosting.", "",
    ]
    text = "\n".join(lines)
    if os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as f:
            f.write(text)
    print(text)


def redact_run(command):
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from register_device import redact
    process = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                               text=True, errors="replace")
    for line in process.stdout:
        print(redact(line), end="", flush=True)
    return process.wait()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    create = sub.add_parser("create", help="create IPA, manifest, and install page")
    create.add_argument("--ipa", required=True)
    create.add_argument("--output", required=True)
    create.add_argument("--build", required=True)
    where = create.add_mutually_exclusive_group(required=True)
    where.add_argument("--repository")
    where.add_argument("--base-url", help="HTTPS directory URL of another host")

    pub = sub.add_parser("publish", help="publish the bundle as a GitHub prerelease")
    pub.add_argument("--directory", required=True)
    pub.add_argument("--repository", required=True)
    pub.add_argument("--build", required=True)

    summ = sub.add_parser("summary", help="write a summary for an artifact-only build")
    summ.add_argument("--directory", required=True)
    summ.add_argument("--build", required=True)

    red = sub.add_parser("redact", help="run a command and redact UDIDs from its output")
    red.add_argument("args", nargs=argparse.REMAINDER)
    args = parser.parse_args()

    if args.command == "create":
        ipas = glob.glob(args.ipa)
        if len(ipas) != 1:
            fail(f"expected one IPA, found {len(ipas)}")
        base = args.base_url or release_base(args.repository, args.build)
        make_bundle(args.ipa, args.output, base, args.build)
        print("Created OTA install bundle.")
    elif args.command == "publish":
        url = publish(args.directory, args.repository, args.build)
        base = release_base(args.repository, args.build)
        for name in ("manifest.plist", "SCTalk.ipa"):
            probe(base + "/" + name)
        summary(args.directory, args.build, url)
    elif args.command == "summary":
        summary(args.directory, args.build)
    elif args.command == "redact":
        command = args.args[1:] if args.args[:1] == ["--"] else args.args
        if not command:
            fail("no command supplied")
        sys.exit(redact_run(command))


if __name__ == "__main__":
    main()
