# CI

## Active: `.github/workflows/ci.yml`
Runs on `macos-latest` for every push to `main`, every pull request, and on demand.
It installs XcodeGen, generates the project, then builds and runs the unit tests on an
iPad simulator with **no code signing and no secrets**. Public repos get free macOS minutes.

## Disabled placeholder: `docs/ci/testflight.yml.disabled`
Uploads a signed build to TestFlight. It is intentionally not under `.github/workflows/`.
Enabling it needs these **human steps** (they cannot be automated):

1. Church Apple Developer Program organisation enrolment approved (D-U-N-S, fee waiver, etc.).
2. App record created in App Store Connect (final name and bundle id).
3. An App Store Connect API key created (Users and Access > Integrations): download the `.p8` once,
   note the Key ID and Issuer ID.
4. Add Actions secrets in the repo/org settings: `ASC_KEY_ID`, `ASC_ISSUER_ID`,
   `ASC_KEY_P8_BASE64` (`base64 -i AuthKey_XXXX.p8`), `TEAM_ID`.
5. Move the file to `.github/workflows/testflight.yml` and run it manually (workflow_dispatch).

Never commit keys, certificates or provisioning profiles (`.gitignore` blocks the usual extensions).
