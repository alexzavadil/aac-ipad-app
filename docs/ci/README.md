# CI

## Active: `.github/workflows/ci.yml`
Runs on `macos-latest` for every push to `main`, every pull request, and on demand.
It installs XcodeGen, generates the project, then builds and runs the unit tests on an
iPad simulator with **no code signing and no secrets**. Public repos get free macOS minutes.
It also checks the app icon, the privacy manifest, and the metadata and privacy manifest
in the built app.

The project uses automatic code signing. The TestFlight upload supplies the team when
exporting for distribution. The unsigned CI still passes
`CODE_SIGNING_ALLOWED=NO`, `CODE_SIGNING_REQUIRED=NO` and an empty `CODE_SIGN_IDENTITY`.

## Manual upload: `.github/workflows/testflight.yml`
Uploads a signed build to TestFlight for internal testing only. It becomes available for
manual runs after this workflow is merged into `main`.

- Manual trigger only (`workflow_dispatch`). The job runs only on `main`, in the `testflight` GitHub environment.
- The environment exists and restricts deployments to the `main` branch. It has **no required reviewers**; the repository maintainer is responsible for starting each run. The upload secrets still need to be added to this environment.
- The build number (`CURRENT_PROJECT_VERSION`, written to `CFBundleVersion`) is **100 + the workflow run number**: 101, 102, and so on. The marketing version stays at `MARKETING_VERSION` in `project.yml` (currently `0.1.0`). Xcode is told not to change either number during export.
- A re-run keeps the same GitHub run number, so re-runs fail before using the key. To retry, start a new manual run.
- Do not delete or move the workflow between uploads: a new workflow starts its run numbers again. If that happens, raise `BUILD_OFFSET` above every build already uploaded. Do the same if manual uploads have used higher numbers.
- The API key is written outside the checkout, in a directory with mode 700 and a file with mode 600. The final step removes it even after a failure or cancellation. The workflow uploads no artifacts.
- Builds are marked internal testing only. Apple does not allow such a build to be sent to external testers or released on the App Store; that needs a new upload with `testFlightInternalTestingOnly` set to false.

### Signing
The team has no registered devices, and a normally signed archive needs an Apple Development
profile, which requires a registered device. The workflow therefore creates an **unsigned
archive**, then `xcodebuild -exportArchive` signs it with cloud-managed distribution signing.
This also avoids creating a development certificate for every ephemeral runner.

SC Talk has no custom entitlements, extensions, or App Groups. Its distribution signature
needs only the standard application identifier, team identifier, Keychain, and distribution
entitlements. The app stores its optional PIN in the default Keychain group, which is the
application identifier. The workflow first exports a signed IPA locally and checks its
signature, provisioning profile, entitlements, and metadata. Only if those checks pass does
it export and upload again with the same settings.

Apple's standard flow creates a development-signed archive, so registering a device remains
the fallback if this export fails. If custom entitlements such as push notifications or App
Groups are added later, revisit this approach, because an unsigned archive does not retain
those entitlements for export.

- https://developer.apple.com/forums/thread/765740
- https://developer.apple.com/forums/thread/686345
- https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles

## TestFlight setup, in order

Publisher: Southern Cross Community Church, Team ID `YAVVG58S3R`. The annual fee is waived
for free apps with no in-app purchases. App: **SC Talk**, bundle ID `org.sc.aac`.
All builds run on GitHub-hosted macOS runners.

**Do not sign the Paid Applications Agreement** (called **Paid Apps** in App Store Connect).
The fee waiver requires that it has not been signed. Keep the app free, with no in-app
purchases.

Never commit keys, certificates or provisioning profiles (`.gitignore` blocks the usual
extensions), and never paste them into issues, chats or logs.

### Completed
- The Account Holder set up the organisation membership.
- The App ID `org.sc.aac` is registered, and the App Store Connect app record for **SC Talk** exists. The app remains free.
- The GitHub environment `testflight` exists, with deployments restricted to `main` and no required reviewers.
- The workflow is in `.github/workflows/testflight.yml` and is manual only.

### 1. Merge the workflow and check unsigned CI — maintainer approval, then bot team
Merge the pull request only after the repository maintainer approves. Manual runs require
the workflow to be on the default branch. Confirm that the unsigned CI passes on `main`.

### 2. Create the API key — Account Holder only
Sign in to App Store Connect as the Account Holder and complete two-factor authentication.
Accept only required updates to the Apple Developer Program License Agreement if one is
pending. **Do not sign the Paid Applications Agreement.**

1. In App Store Connect, **Users and Access** → **Integrations**. If API access has not been requested, click **Request Access**, agree to the API terms, and click **Submit**.
2. Open **Team Keys**, click **Generate API Key** (or the add button), name the key, and under **Access** select **Admin**.
3. Download the `.p8` key immediately; it can be downloaded only once. Note the Key ID and the Issuer ID.
4. Keep the key private. After step 3, store it securely or delete the local copy.

### 3. Add the environment secrets — repository maintainer
In the GitHub repository, open **Settings** → **Environments** → `testflight`.
Under **Environment secrets**, add only:
- `ASC_KEY_ID`: the Key ID.
- `ASC_ISSUER_ID`: the Issuer ID.
- `ASC_KEY_P8_BASE64`: the base64 encoding of the `.p8` file.
- `TEAM_ID`: `YAVVG58S3R`.

On Linux, write the encoded key to a private file, use that file to fill in the GitHub
secret, then delete the encoded file:
```sh
(umask 077; base64 -w 0 ~/Downloads/AuthKey_XXXX.p8 > ~/asc-key.base64)
```

Do not copy these secrets into repository or organisation secrets.

### 4. Start the upload — repository maintainer
After confirming the unsigned CI is green, start the manual **TestFlight** workflow on
GitHub from `main`. There is no separate environment approval step. The workflow creates an
unsigned archive, checks it, exports a distribution-signed IPA, verifies the signature and
entitlements, and uploads the build. Afterwards the bot team checks the public workflow log
and confirms that the key-removal step succeeded.

### 5. Distribute to internal testers — Account Holder
1. Wait for Apple to finish processing the build. If it shows missing export compliance, check the build's export compliance declaration.
2. In **Apps** → **SC Talk** → **TestFlight**, click the add button (+) next to **Internal Testing**, name the group, and click **Create**. Optionally select **Enable automatic distribution**.
3. Click **Invite Testers**, select the testers, and click **Add**. For the first test, invite only the Account Holder.
4. If automatic distribution is off, click **Add Builds**, choose the build, click **Next**, enter **What to Test**, and click **Add**.
5. On an iPad running iPadOS 17 or later, install Apple's **TestFlight** app, accept the invitation, and install SC Talk.
6. Report test results to the bot team. Upload a new build before 90 days pass.

Other people can be internal testers only if the Account Holder first adds them under
**Users and Access** → **People**, with the Account Holder, Admin, App Manager, Developer or
Marketing role, and gives them access to the app. Anyone else is an external tester, which
requires TestFlight App Review. The Account Holder confirms fee-waiver eligibility when the
membership renews.

## Manual ad hoc install: `.github/workflows/adhoc.yml`
Builds SC Talk for direct installation on registered iPads, for example an iPad whose
Apple Account cannot use TestFlight because of its age. This is a separate workflow;
.github/workflows/testflight.yml is unchanged. Both are manual only, run only on main,
and use the same GitHub environment, testflight, which restricts deployments to main.
No new secrets are needed. This workflow uploads nothing to App Store Connect or the App Store.

### Register a device and build
After this workflow is merged into main, register an iPad and build in one run:

    gh workflow run adhoc.yml --repo alexzavadil/aac-ipad-app --ref main \
      -f udid="<iPad UDID>" -f device_name="SC Talk test iPad"

If the iPad is already registered, including through the Apple developer portal, omit
both inputs:

    gh workflow run adhoc.yml --repo alexzavadil/aac-ipad-app --ref main

Other uses:

    # Register only
    gh workflow run adhoc.yml --repo alexzavadil/aac-ipad-app --ref main \
      -f udid="<iPad UDID>" -f device_name="SC Talk test iPad" -F register_only=true

    # List registered devices only
    gh workflow run adhoc.yml --repo alexzavadil/aac-ipad-app --ref main -F register_only=true

    # Build and save only a workflow artifact; do not publish a prerelease
    gh workflow run adhoc.yml --repo alexzavadil/aac-ipad-app --ref main -f hosting=artifact-only

scripts/register_device.py uses the App Store Connect API with the existing key.
It accepts modern UDIDs (00008xxx-xxxxxxxxxxxxxxxx, 25 characters including the dash)
and legacy 40-character hexadecimal UDIDs. An existing enabled device is reused.
A disabled device causes the run to fail; re-enable it in the developer portal if needed.
The workflow masks the supplied UDID and redacts UDIDs from Xcode export output.
Workflow inputs are not GitHub secrets, and the repository is public: never commit a
UDID, and use a generic device name rather than a child's name.

Apple allows up to 100 iPads per membership year. Disabling a device does not free its
slot during that year.
https://developer.apple.com/help/account/devices/devices-overview/

The script can also run locally with ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8_BASE64 and
TEAM_ID set in the environment. With no input it lists devices. To register, also set
SC_TALK_DEVICE_UDID and optionally SC_TALK_DEVICE_NAME. It needs only Python and OpenSSL.

### Signing and build numbers
The workflow archives without signing, then exports with method release-testing
(Apple's current name for ad hoc distribution), destination export, and automatic signing.
-allowProvisioningUpdates and the existing API key let Xcode use cloud-managed distribution
signing and create or update the Xcode-managed ad hoc profile. Apple states that Xcode
manages ad hoc provisioning profiles for you when automatic signing is used.
https://developer.apple.com/help/account/provisioning-profiles/create-an-ad-hoc-provisioning-profile/
https://developer.apple.com/help/account/certificates/cloud-managed-certificates/

The same cloud-signing setup worked for TestFlight, but the first ad hoc export must
still confirm that it works for ad hoc distribution. An ad hoc profile needs at least one
registered, enabled device. If there is none, the workflow stops before archiving; if a
device were unavailable at export, Xcode would fail. Register the iPad and start a new run.

Ad hoc build numbers are **10000 + the ad hoc workflow run number**: 10001, 10002, and so on.
As with TestFlight, do not re-run a completed run; start a new manual run. If GitHub
never assigned a runner, starting a new manual run is also the way to retry.

The verifier requires an Apple Distribution signature, no debugging entitlement, and an
unexpired provisioning profile that lists devices. It prints only the number of devices.
If a UDID was supplied to that run, it also checks that the profile includes that device.
Automatic profiles normally include all enabled registered devices, not just one.

### Hosting and installing
GitHub prereleases are the hosting option implemented here because they need no GitHub
Pages, no new account, and no new secret. The workflow uses its temporary GITHUB_TOKEN.
After verifying the IPA, it always saves a workflow artifact, SCTalk-adhoc-<build>, for
14 days. By default it also publishes a prerelease tagged adhoc-<build>.

The bundle contains:
- SCTalk.ipa
- manifest.plist, with bundle identifier org.sc.aac, the MARKETING_VERSION, and title "SC Talk"
- index.html, a small page with the install link
- install-link.txt, containing only the install link

The install link is in the workflow run summary and in the description of the prerelease:
https://github.com/alexzavadil/aac-ipad-app/releases
Send that itms-services link to the iPad as a tappable link (for example in an email or
message), or paste it into Safari's address bar, then tap **Install**. GitHub downloads
attached HTML files instead of displaying them as web pages, so the attached index.html
is intended for use on another web host.

**Compatibility is unverified.** A public GitHub release download returns an HTTP 302
redirect to release-assets.githubusercontent.com, which serves the file as
application/octet-stream with Content-Disposition: attachment. Apple requires the
manifest and app to be available over HTTPS with a trusted certificate. Its documentation
does not say whether the iPad installer follows these redirects or accepts this content
type. The first installation on the iPad must confirm whether GitHub hosting works.

If it does not work, download the artifact and put the files on an HTTPS host that serves
them directly, without redirects or sign-in:
- Cloudflare Pages, Netlify, or another static HTTPS host, using an existing account.
- GitHub Pages, only if the maintainer separately approves enabling it.
Regenerate the manifest and page for that host, then upload all the files:

    python3 scripts/adhoc_bundle.py create --ipa SCTalk.ipa --output build/adhoc-other \
      --build 10001 --base-url https://example.com/sctalk

Replace the build number and example URL. Open index.html in Safari on the iPad.
A GitHub Actions artifact cannot itself be used as an over-the-air install host because
downloading it requires a GitHub login and returns a ZIP file. As another fallback, the
IPA can be installed with Apple Configurator or Finder from a computer.

**Public files:** anyone can download the prerelease files, and workflow artifacts in a
public repository can also be downloaded. The IPA contains its provisioning profile,
which lists the registered devices' UDIDs. The app itself installs only on those devices.
If the UDID should not be exposed, do not publish the IPA; use artifact-only only with
the understanding that artifacts in a public repository are not fully private either.
Delete an old prerelease if it is no longer needed.

### On the iPad
- The iPad needs iPadOS 17 or later and an internet connection to install and for Apple's first-launch check.
- Apple says Developer Mode is for development-signed applications. The verifier requires the ad hoc build to use a distribution certificate with debugging disabled, so Developer Mode should not be needed. Apple does not name ad hoc distribution explicitly in that description; confirm on the first launch. Some developers have reported a Developer Mode prompt with ad hoc builds, in some cases caused by an old development profile on the device.
  - https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device
  - https://developer.apple.com/videos/play/wwdc2022/110344/
- Screen Time restrictions on installing apps may still block the installation.
- Ad hoc builds do not update automatically. To update, or to add another iPad, run the workflow again and install the new build over the existing one. Keep the installed app unless its data can be lost.
- Ad hoc provisioning profiles usually last about a year. The app stops opening when its profile expires; install a new build before then.

Run the offline tests with:

    python3 -m unittest discover -s scripts/tests -v

## Publishing the privacy policy
Publishing `docs/privacy-policy.md` and enabling GitHub Pages are separate decisions for
the repository maintainer. Do not publish either as part of using TestFlight. The app's configured privacy
URL is `https://alexzavadil.github.io/aac-ipad-app/privacy-policy`, which works only after
GitHub Pages is enabled. Before external testing or App Store release, provide a working
privacy policy URL in App Store Connect.

## Verified facts (30 December 2026)
- **Signing role:** Account Holders and Admins can cloud sign for App Store Connect distribution by default. Apple's role table gives Admin full access to create cloud-managed certificates. Source for API keys and roles: the Xcode 13 release notes and the role pages below. No current Apple document was found that names the API key role specifically; reports on Apple Developer Forums say cloud distribution signing from `xcodebuild` needs an Admin API key. Use a **team** key, because individual keys cannot use provisioning endpoints.
  - https://developer.apple.com/help/account/certificates/cloud-managed-certificates/
  - https://developer.apple.com/help/account/access/roles/
  - https://developer.apple.com/videos/play/wwdc2021/10204/
  - https://developer.apple.com/documentation/xcode-release-notes/xcode-13-release-notes
  - https://developer.apple.com/documentation/appstoreconnectapi/creating-api-keys-for-app-store-connect-api
  - https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/
  - https://developer.apple.com/forums/thread/698117
- **App record:** the App Store Connect API cannot create a new app. Create it on the App Store Connect website; the Xcode Organizer can also prompt to create one during distribution. The API can register a bundle ID.
  - https://developer.apple.com/documentation/appstoreconnectapi/apps
  - https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/
  - https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases
  - https://developer.apple.com/help/account/identifiers/register-an-app-id/
- **Internal testing:** up to 100 App Store Connect users with an eligible role. Apple describes TestFlight App Review for external testers; internal beta states include no App Review state, but export compliance must still be satisfied.
  - https://developer.apple.com/testflight/
  - https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/
  - https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/
  - https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-test-information/
  - https://developer.apple.com/documentation/appstoreconnectapi/internalbetastate
- **Privacy policy:** Apple says a privacy policy URL is required for iOS apps and for all apps under App Review Guideline 5.1.1. Apple's internal-testing instructions do not list a privacy policy URL as a prerequisite, and do not explicitly say that internal testing is exempt.
  - https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/
  - https://developer.apple.com/app-store/review/guidelines/
  - https://developer.apple.com/documentation/appstoreconnectapi/betaapplocalization
- **Expiry:** TestFlight builds are available for 90 days. See the TestFlight overview above.
- **Minimum toolchain:** since 28 April 2026, Xcode 26 or later with the iOS 26 / iPadOS 26 SDK or later. Starting April 2027, the iOS 27 SDK is required. Since 9 September 2026, uploaded apps must target iOS 13 or later. GitHub's `macos-latest` is currently macOS 26 with Xcode 26.6; GitHub also offers `xcode-27`, whose image has Xcode 27.1 as default. Before April 2027, switch the upload workflow to a runner with Xcode 27 or later and confirm the build still passes.
  - https://developer.apple.com/news/upcoming-requirements/
  - https://developer.apple.com/news/?id=k1mtkt1k
  - https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/
  - https://github.com/actions/runner-images
- **Export options:** `method` = `app-store-connect`, `destination` = `upload`, `signingStyle` = `automatic`, `teamID`, `manageAppVersionAndBuildNumber`, and `testFlightInternalTestingOnly`. Apple's definitive reference is `xcodebuild -help` on a Mac. The web documentation confirms the destinations and the corresponding Xcode options; not every plist key below is listed in Apple's web documentation.
  - https://developer.apple.com/forums/thread/773749 (Apple engineer, `method`)
  - https://developer.apple.com/documentation/xcode-release-notes/xcode-10-release-notes (`destination`)
  - https://developer.apple.com/documentation/xcode/preparing-your-app-for-distribution
  - https://developer.apple.com/documentation/xcode/customizing-your-distribution-method
  - https://developer.apple.com/forums/thread/693862 (`manageAppVersionAndBuildNumber`)
  - https://developer.apple.com/forums/thread/759317 (`testFlightInternalTestingOnly`)
- **Privacy manifest:** since 1 May 2024, apps using required-reason APIs must declare approved reasons. SC Talk uses only UserDefaults, to store settings accessible only to the app (`CA92.1`). It does not use file timestamp, system boot time, disk space or active keyboard APIs, and links no third-party SDKs.
  - https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api
  - https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype
  - https://developer.apple.com/documentation/bundleresources/privacy-manifest-files
  - https://github.com/yonaskolb/XcodeGen/blob/master/Docs/ProjectSpec.md
- **App metadata:** the icon is a single 1024×1024 opaque RGB PNG; XcodeGen's default Info.plist versions are fixed, so `project.yml` now maps both version keys to the build settings. `ITSAppUsesNonExemptEncryption` is false because the app implements no encryption of its own (the optional PIN is stored by Apple's Keychain). Photos are chosen with the system PhotosPicker.
  - https://developer.apple.com/documentation/xcode/configuring-your-app-icon
  - https://github.com/yonaskolb/XcodeGen/blob/2.49.1/Sources/XcodeGenKit/InfoPlistGenerator.swift
  - https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleversion
  - https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundleshortversionstring
  - https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption
  - https://developer.apple.com/documentation/bundleresources/information-property-list/cfbundlelocalizations
  - https://developer.apple.com/documentation/bundleresources/information-property-list/uisupportedinterfaceorientations
- **Fee waiver and agreements:**
  - https://developer.apple.com/help/account/membership/fee-waivers/
  - https://developer.apple.com/help/app-store-connect/manage-agreements/sign-and-update-agreements/
- **GitHub environments, permissions and run numbers:** environments are available for public repositories on all current plans.
  - https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments
  - https://docs.github.com/en/actions/reference/workflows-and-actions/contexts
  - https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows
  - https://docs.github.com/en/actions/reference/security/secure-use

## Risks to check on the first upload
- Exporting an unsigned archive is not Apple's standard archive flow. The first run must confirm that the exported app has the expected signature and entitlements; the workflow stops before upload if the check fails. The fallback is to register an iPad in the developer account and restore signed archiving.
- Xcode automatic signing may create distribution signing assets in the church's Apple account.
- The GitHub environment has no required reviewers. Anyone with write access to the repository who can change workflows could affect uploads, so limit write access and protect `main`.
- An Admin API key can access every app in the team. Keep it only in the protected environment, and revoke it if it is exposed or no longer needed.
