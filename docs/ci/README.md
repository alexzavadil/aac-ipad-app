# CI

## Active: `.github/workflows/ci.yml`
Runs on `macos-latest` for every push to `main`, every pull request, and on demand.
It installs XcodeGen, generates the project, then builds and runs the unit tests on an
iPad simulator with **no code signing and no secrets**. Public repos get free macOS minutes.
It also checks the app icon, the privacy manifest, and the metadata and privacy manifest
in the built app.

The project uses automatic code signing, but the team is supplied only by the TestFlight
workflow. No team changes are needed for the unsigned CI, which still passes
`CODE_SIGNING_ALLOWED=NO`, `CODE_SIGNING_REQUIRED=NO` and an empty `CODE_SIGN_IDENTITY`.

## Disabled: `docs/ci/testflight.yml.disabled`
Uploads a signed build to TestFlight for internal testing only. It is intentionally not
under `.github/workflows/`. Keep it disabled until Alex approves enabling it.

- Manual trigger only. The job runs only on `main`, in the protected `testflight` GitHub environment.
- The build number (`CURRENT_PROJECT_VERSION`, written to `CFBundleVersion`) is **100 + the workflow run number**: 101, 102, and so on. The marketing version stays at `MARKETING_VERSION` in `project.yml` (currently `0.1.0`). Xcode is told not to change either number during export.
- A re-run keeps the same GitHub run number, so re-runs fail before using the key. To retry, start a new manual run.
- Do not delete or move the enabled workflow between uploads: a new workflow starts its run numbers again. If that happens, raise `BUILD_OFFSET` above every build already uploaded. Do the same if manual uploads have used higher numbers.
- The API key is written outside the checkout, in a directory with mode 700 and a file with mode 600. The final step removes it even after a failure or cancellation. The workflow uploads no artifacts.
- Builds are marked internal testing only. Apple does not allow such a build to be sent to external testers or released on the App Store; that needs a new upload with `testFlightInternalTestingOnly` set to false.

## TestFlight setup, in order

Reported on 30 December 2026: Southern Cross Community Church, Organisation, Team ID
`YAVVG58S3R`; Account Holder Alexander Zavadil; annual fee waived for free apps with no
in-app purchases; renews 30 December 2027. App: **SC Talk**, bundle ID `org.sc.aac`.
Alex has no Mac, so all builds run on GitHub-hosted macOS runners.

**Do not sign the Paid Applications Agreement** (called **Paid Apps** in App Store Connect).
The fee waiver requires that it has not been signed. Keep the app free, with no in-app
purchases.

Never commit keys, certificates or provisioning profiles (`.gitignore` blocks the usual
extensions), and never paste them into issues, chats or logs.

### 1. Review and allow the preparation branch — Alex
Review the local preparation changes and decide separately when to push, open a pull request, and merge.
Pushing changes to GitHub workflow files requires a GitHub credential permitted to change
workflows.

### 2. Merge the preparation changes and check unsigned CI — bot team
Only after Alex's approval and explicit instruction: push the branch, open a pull request,
and merge it when instructed. Confirm that the unsigned CI passes on `main` and that
`docs/ci/testflight.yml.disabled` is still disabled.

### 3. Sign in and check agreements — Alex only
Sign in to the Apple Developer website and App Store Connect as the Account Holder,
completing two-factor authentication, and select Southern Cross Community Church.
Accept only the required Apple Developer Program License Agreement or its updates if one is
pending. **Do not sign the Paid Applications Agreement.**

### 4. Register the bundle ID — Alex
In **Certificates, Identifiers & Profiles**, click **Identifiers**, then the add button (+).
Select **App IDs**, choose **Explicit App ID**, enter `org.sc.aac`, and click **Register**.
Skip this if `org.sc.aac` is already registered.

### 5. Create the app record — Alex
In App Store Connect, open **Apps**, click the add button (+), then **New App**.
Select the iOS platform, enter the name **SC Talk**, choose a primary language (English),
select bundle ID `org.sc.aac`, enter a unique SKU such as `sc-talk`, and click **Create**.
If Apple asks for a developer name, use one that complies with Apple's requirements.
Keep the app free. Apple requires the Account Holder to have signed the latest agreement
in the **Business** section before an app can be added. If Apple presents the Paid
Applications Agreement, stop and do not sign it.

### 6. Create the API key — Alex only
1. In App Store Connect, **Users and Access** → **Integrations**. If API access has not been requested, click **Request Access**, agree to the API terms, and click **Submit**.
2. Open **Team Keys**, click **Generate API Key** (or the add button), name the key, and under **Access** select **Admin**.
3. Download the `.p8` key immediately; it can be downloaded only once. Note the Key ID and the Issuer ID.
4. Keep the key private. After step 7, store it securely or delete the local copy.

### 7. Create the protected GitHub environment and secrets — Alex
In the public GitHub repository, open **Settings** → **Environments** → **New environment**,
and create `testflight`. **Create and protect it before enabling the workflow**, because
referencing a missing environment creates an unprotected one.

1. Select **Required reviewers** and add Alex. Leave **Prevent self-review** off if Alex will both start and approve runs. Disable administrator bypass of the protection rules if desired, then click **Save protection rules**.
2. Under **Deployment branches**, limit deployments to the branch `main`.
3. Under **Environment secrets**, add only:
   - `ASC_KEY_ID`: the Key ID.
   - `ASC_ISSUER_ID`: the Issuer ID.
   - `ASC_KEY_P8_BASE64`: the base64 encoding of the `.p8` file.
   - `TEAM_ID`: `YAVVG58S3R`.

   On Linux, write the encoded key to a private file, use that file to fill in the GitHub
   secret, then delete the encoded file:
   ```sh
   (umask 077; base64 -w 0 ~/Downloads/AuthKey_XXXX.p8 > ~/asc-key.base64)
   ```
4. Do not copy these secrets into repository or organisation secrets.

### 8. Enable the workflow — bot team, after Alex approves
After Alex explicitly approves enabling:
1. Move `docs/ci/testflight.yml.disabled` to `.github/workflows/testflight.yml` on a new branch.
2. Open a pull request for Alex to review. Merge only when instructed, because manual runs require the workflow to be on the default branch.
3. Confirm the unsigned CI on `main` passes.

### 9. Start the upload — bot team starts only if authorised; Alex approves
Start the manual TestFlight workflow from `main`. Alex approves the pending `testflight`
deployment. The workflow archives, checks the built app, signs it with cloud-managed
distribution signing, and uploads it. Afterwards the bot team checks the public workflow
log and confirms that the key-removal step succeeded.

### 10. Distribute to internal testers — Alex
1. Wait for Apple to finish processing the build. If it shows missing export compliance, check the build's export compliance declaration.
2. In **Apps** → **SC Talk** → **TestFlight**, click the add button (+) next to **Internal Testing**, name the group, and click **Create**. Optionally select **Enable automatic distribution**.
3. Click **Invite Testers**, select the testers, and click **Add**. The simplest first tester is Alex's own Account Holder account.
4. If automatic distribution is off, click **Add Builds**, choose the build, click **Next**, enter **What to Test**, and click **Add**.
5. On an iPad running iPadOS 17 or later, install Apple's **TestFlight** app, accept the invitation, and install SC Talk.
6. Report test results to the bot team. Upload a new build before 90 days pass.

Other people can be internal testers only if Alex first adds them under **Users and Access**
→ **People**, with the Account Holder, Admin, App Manager, Developer or Marketing role, and
gives them access to the app. Anyone else is an external tester, which requires TestFlight
App Review. The membership renewal date is 30 December 2027; Alex confirms fee-waiver
eligibility at renewal.

## Publishing the privacy policy
Publishing `docs/privacy-policy.md` and enabling GitHub Pages are separate decisions for
Alex. Do not publish either as part of enabling TestFlight. The app's configured privacy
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
- A new Apple team has no registered devices. Archiving normally creates a development-signed build before export re-signs it for distribution. If the archive fails for lack of a development certificate or device, stop and investigate; the workflow does not register devices automatically.
- If the app name **SC Talk** is unavailable on the App Store, choose another App Store name.
- Xcode automatic signing may create signing assets in the church's Apple account.
- An Admin API key can access every app in the team. Keep it only in the protected environment, and revoke it if it is exposed or no longer needed.
