# AAC iPad App — v1 Technical Plan

**Status:** Updated with product decisions  
**Updated:** 7 December 2026 (Australia/Melbourne)  
**Previous draft:** 30 November 2026  
**Owner:** Lead iOS developer (bot team)  
**Product owner:** Alex Zavadil (Melbourne, Australia)  
**Publisher:** Southern Cross Community Church (legal name as it should appear as seller: SOUTHERN CROSS COMMUNITY CHURCH)  
**Who codes:** The bot team writes, builds, and tests all software. Alex and church officers only complete human-required steps (account sign-ins, identity checks, legal agreements, TestFlight on Alex’s iPad, and approvals).

**Working assumptions (decided 7 December 2026):**

- Completely **free** App Store app: no paid edition, no in-app purchases, no ads, no paid voices or symbol add-ons.
- Published under the church as an Apple Developer Program **organisation** enrolment (Apple Account email `developer@sc.org.au`). A nonprofit fee waiver has been requested. Enrolment and the waiver are **in progress**. Signing and TestFlight wait until membership is approved.
- iPadOS only for v1, with iPhone-friendly layouts where practical. Swift + SwiftUI. Fully offline: no server, no accounts, no analytics.
- Alex has **no Mac**. All compiles, signing, and uploads run on GitHub-hosted macOS runners. Device testing is TestFlight on Alex’s iPad only.
- Public GitHub repo under the `alexzavadil` account to start (free unlimited standard macOS Actions minutes). The repo may later transfer to a church GitHub organisation (see §5).
- App name: **SC Talk** (final, confirmed by Alex). Bundle ID: `org.sc.aac`. Both are set in one place in `project.yml`.
- Feature scope follows the PM Feature Set Page ([Free AAC App v1: Feature Set](https://cursor.com/canvas/store-1d4b9efe-f5e2-4e73-a869-3e3706ecec01/c28fb6e9-8527-41c6-bec5-fb10a52af8e2)), with one technical adjustment: Apple Personal Voice is **optional where available**, not a v1 must-have, because it is not offered in Australian English.

This document is a technical plan, not legal advice. Licence conclusions and Apple’s enrolment or fee-waiver outcome should be re-checked before shipping.

---

## 1. MVP feature list

Version one ships the must-have set from the Feature Set Page, so a person has a reliable offline voice, a consistent core-word home board, and enough personalisation to talk about their own life. This is a communication aid, not a church-content app, and store text must not claim to replace a speech pathologist or treat a medical condition.

**Audience (pending Alex’s confirmation):** beginning communicators; mainly children, but not babyish; usable by teens and adults; an adult system voice available in the picker.

### Core-word home board and folders

- A home screen of high-frequency core words (pronouns, verbs, descriptors, questions, negation) that combine into many messages, plus links to personal fringe words.
- Starter vocabulary is an **original** board informed by Project Core’s 36-word Universal Core ([CC BY-SA 4.0](https://project-core.com/communication-systems/)); attribute Project Core. Do not copy commercial layouts (Crescendo, WordPower, Unity, PODD, LAMP, Speak for Yourself, and similar).
- **36 core words** on the home board (a 6x6 grid), growing to 64 on an 8x8 grid; the default grid is 4x4 (16 words), chosen at first run and changeable in Settings. Seats are fixed and presets only hide cells. **Eight fringe folders** (221 words): People, Places, Food and drink, Feelings, Activities, School, Home, Body and health (the earlier Church folder was removed on the Clinical Advisor's advice). The word list, colours and layout come from `docs/clinical/` and are generated into JSON by `scripts/generate_vocabulary.py`. Pictures come from Mulberry Symbols (CC BY-SA 4.0) and, for fringe words and the 8x8 extras only, OpenMoji (CC BY-SA 4.0); core words without a good match are styled text buttons.
- The word list, layout, colour, and symbol mapping are stored as **versioned JSON** in the repo so the Clinical Advisor can review and the app can seed SwiftData on first launch. Subsequent launches never overwrite the user’s customisations.
- Families can add names and personal words into fringe folders, or into reserved personal slots, **without shifting the core-word layout**.

### Symbol grid, stable positions, and colour

- A grid of symbol-plus-text buttons. Tapping a folder opens that folder’s grid; a back control returns to the parent.
- **Default grid 6×6**, with caregiver presets **4×4, 6×6, and 8×8**. Shrinking the grid **hides or masks** buttons that do not fit; it **never moves** remaining buttons. That preserves motor planning.
- Once a word is placed, it stays in the same place as the vocabulary grows, except by a deliberate, documented clinical change.
- Button backgrounds use a **modified Fitzgerald colour key** (people/pronouns yellow, verbs green, nouns orange, adjectives blue, questions purple, function words grey — exact map to be signed off by the Clinical Advisor). Colour is never the only way to tell buttons apart.
- Minimum tap target **60 pt**. At least the 4×4 (and 6×6) layouts must be keyguard-friendly: even spacing and a usable margin. Portrait is supported; landscape is the primary iPad layout.

### Message bar and on-device speech

- Tapping a speech button appends its word or phrase to a message bar at the top. The user can speak the message, delete a word, or clear the bar.
- Speech uses `AVSpeechSynthesizer` only. No cloud TTS, no runtime audio downloads, no subscription voices.
- Default voice: an on-device Australian English voice (`en-AU`, e.g. Karen). The picker lists installed voices, highlights `en-AU` (including Enhanced or Premium voices if the user has downloaded them in iPad Settings), and explains how to download those free system voices. Prefer enhanced/premium `en-AU` when installed. If no `en-AU` voice is present, fall back to `en-GB`, then `en-US`, and point the user to Settings → Accessibility → Spoken Content → Voices.
- Settings include speaking **rate** and **pitch**, with a reset to a comfortable default.
- **Apple Personal Voice is optional, not a v1 must-have.** It is not available in Australian English. If the device has a Personal Voice in another supported language and the user has authorised it, offer it in the voice list; never require it, and never imply an Australian Personal Voice exists.
- v1 UI language and spoken labels are **Australian English only**, using String Catalogs (`Localizable.xcstrings`) so further locales can be added later without restructuring.

### Editing, lock, photos, and first-run

- A caregiver unlocks edit mode with a **press-and-hold** gesture, plus an **optional 4-digit PIN** stored in the **Keychain** (not in SwiftData, never in plaintext). When locked, the app is a communication surface only.
- In edit mode, a caregiver can add, hide, relabel, reorder (fringe only, without moving core), and delete personal buttons and folders. A custom button has a label, optional different spoken text, a colour, and an image from the shipped symbol set, the photo library, or the camera. Photos stay in the app container.
- Required Info.plist usage strings for photo library and camera.
- A **short first-run setup**: Australian English as the default, pick a voice, add a few names, lock editing, and start. Expert settings stay in the background.
- In-app help explains iPad **Guided Access** as a complementary device-level lock. v1 does not build a custom switch scanner.

### Backup and About

- **Export and import** the user’s board (words, layout, photos) as a **single file** through the Files app and AirDrop. No cloud account. iCloud sync is post-v1.
- An About / Credits screen with required symbol and vocabulary attribution, a link to the app privacy policy, a clear statement that the app collects no data and works offline, and a credit to Southern Cross Community Church as publisher. No religious imagery in the UI or icon.

### Accessibility (release requirement)

| Requirement | v1 approach |
|---|---|
| VoiceOver | Every button, folder, message-bar item, and control has a spoken label and, where useful, a hint. Decorative images beside a visible word are hidden from VoiceOver so the word is not spoken twice. Declare support only after a real-iPad test. |
| Switch Control | Rely on system Switch Control. Focus order: message bar and its actions first, then core words in their stable order, then folders, then secondary chrome. No gesture-only actions; do not trap focus. |
| Large targets / keyguard | Minimum 60 pt cells; even spacing; margin that can sit under a keyguard on the large-button layouts. |
| Dynamic Type | Labels use text styles and scale. Overflow wraps or slightly reduces size within a tested minimum; never disable Dynamic Type. |
| High contrast | A high-contrast setting (and respect for Increase Contrast / Differentiate Without Colour). Sufficient contrast in light and dark mode. High-contrast and dark themes must not change word locations. (A fuller high-contrast / dark-mode pass is also listed as a v1.x should-have; v1 still ships usable contrast.) |
| Other | Support Reduce Motion. Keep the unlock and PIN fields accessible. Test VoiceOver, Switch Control, and larger text on Alex’s iPad via TestFlight. |

### v1.x should-have (not in the first store release)

Quick phrases; keyboard with word prediction; fuller grid-size progression guidance; hold duration / select-on-release; richer high-contrast and dark mode; word search that shows the path; focus-without-hiding teaching mode; short aided-language modelling guidance; using the same export file on a second iPad for partner modelling.

### Explicitly out of scope for v1

Accounts, analytics, ads, any server, iCloud/CloudKit sync, multi-user profiles, in-app symbol-store downloads, custom in-app scanning, eye gaze, word prediction / typable keyboard (v1.x), grammar helpers, bilingual boards, a 16,000-word system, medical or evangelistic claims, paid engines (Acapela, ElevenLabs) and paid or NC-licensed symbol libraries (SymbolStix, PCS, Widgit, ARASAAC, Sclera), iPhone as a published target (layouts may be iPhone-friendly; the store listing is iPad). Personal Voice is not required to ship.

---

## 2. Architecture

### Stack and minimum OS

- **UI:** SwiftUI, iPad-first (landscape primary, portrait supported, layouts kept iPhone-friendly).
- **Persistence:** SwiftData, on-device only. Starter vocabulary is seeded from bundled JSON. No CloudKit in v1.
- **Speech:** `AVFoundation` (`AVSpeechSynthesizer`). Personal Voice only via `AVSpeechSynthesisVoice` when the system exposes one and the user authorises it.
- **Secrets:** Caregiver PIN in the Keychain.
- **Localisation:** String Catalogs, `en-AU` only in v1.
- **Minimum deployment target: iPadOS 17.0.** SwiftData requires iPadOS 17.0 or later ([Apple SwiftData docs](https://developer.apple.com/documentation/swiftdata)). That target also keeps devices iPadOS 18 dropped: iPad (6th generation, 2018), 12.9-inch iPad Pro (2nd generation), and 10.5-inch iPad Pro ([iPadOS 17 availability](https://www.apple.com/newsroom/2023/09/ipados-17-is-now-available/), [iPadOS 18 compatibility](https://support.apple.com/en-us/104986)). AAC users often use older school or funded iPads, and no v1 must-have needs iPadOS 18 or 26 APIs. Apple’s 7 June 2026 App Store figures show 68% of all iPads, and 79% of iPads introduced in the last four years, already on iPadOS 26 ([Apple App Store support](https://developer.apple.com/support/app-store/)); targeting 17 is inclusive, not a drag on current devices.
- **SDK:** latest stable Xcode on GitHub’s macOS runners (see §5).
- **Identifiers:** bundle ID `org.sc.aac`. Seller name on the store will be the legal entity, SOUTHERN CROSS COMMUNITY CHURCH.

### SwiftData models

- **`Board`** — A grid: name, column/row counts for the *display preset* (4×4 / 6×6 / 8×8), the underlying stable layout coordinates, ordered items, and whether it is the default home board.
- **`SymbolItem`** — `id`, display `label`, `spokenText`, optional bundled `assetName`, optional `customImage` (external data), `backgroundColor` / part-of-speech colour, `kind` (speak vs folder), optional `childBoard`, stable `gridRow` / `gridColumn` (never recalculated when the preset shrinks), `sortOrder`, `isCore`, `isPinned`, `isHiddenByUser`, `licenceSource`.
- **`Category`** — Named grouping for the eight fringe folders and the editor’s picker; a folder `SymbolItem` points at a `Board`.
- **`AppSettings`** — Singleton: voice identifier, rate, pitch, language tag (`en-AU`), high-contrast flag, grid preset, first-run completed flag. The PIN is **not** stored here.

Seed from JSON on first launch if the store is empty. Backup export is a single archive (JSON layout + images) suitable for Files and AirDrop.

### MVVM-lite

- SwiftUI views own simple `@Query` screens.
- A small observable type per feature where logic is more than binding: `SpeechService`, `MessageBarModel`, `BoardEditorModel`, `CaregiverLock`, `BackupService`.
- `SpeechService` is the only object that talks to `AVSpeechSynthesizer`.
- Side effects (photo import, Keychain PIN, seed data, backup) live in services, not views.

### Folder and module layout

Single app target for v1. Source of truth for the Xcode project is `project.yml`, generated by [XcodeGen](https://github.com/yonaskolb/XcodeGen) in CI. Do not hand-edit `.xcodeproj`.

```
aac-app/
  project.yml
  fastlane/
  docs/
  .github/workflows/
  App/
    AACApp.swift
    RootView.swift
    FirstRun/
  Models/
    Board.swift
    SymbolItem.swift
    Category.swift
    AppSettings.swift
    ModelContainer+Setup.swift
  Features/
    Board/          # grid, folders, masking by preset, Fitzgerald colours
    MessageBar/
    Editor/
    Settings/
    CaregiverLock/
    Backup/
  Services/
    SpeechService.swift
    PhotoImportService.swift
    SymbolCatalog.swift
    PinKeychain.swift
    BackupService.swift
  Resources/
    Vocabulary/     # versioned JSON for Clinical Advisor review
    Symbols/        # Mulberry (and any approved OpenMoji)
    Credits/
    Localizable.xcstrings
    Assets.xcassets
  Tests/
```

---

## 3. Symbol sets and licences

v1 ships Mulberry as the default pictogram set, optionally a small number of unchanged OpenMoji where Mulberry has no good match (Clinical Advisor to review mixing styles; prefer Mulberry on the home board), SF Symbols for app chrome only, and user photos for personal fringe. Assets stay under `Resources/Symbols/` so a set can be swapped later. Credits live on the About screen and, where appropriate, in the store description.

Checked 30 November 2026 against the publishers’ own terms; re-check before submission.

| Set | Licence | Use in this free app | Recommendation |
|---|---|---|---|
| **Mulberry Symbols** (Steve Lee; earlier work by Garry Paxton) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Publisher: [mulberrysymbols.org](https://mulberrysymbols.org/) | Yes, with attribution. Commercial use is allowed; we are not charging at all. Derived symbols must stay CC BY-SA. | **Default v1 set.** Do not modify artwork in v1 unless we publish those derivatives under CC BY-SA 4.0. Credit line (as published at mulberrysymbols.org): “Mulberry Symbols by Steve Lee are licenced under the Creative Commons Attribution-ShareAlike 4.0 License. See https://mulberrysymbols.org for details.” |
| **OpenMoji** | [CC BY-SA 4.0](https://www.openmoji.org/faq/). Commercial use allowed with attribution; ShareAlike applies to adapted emoji, not to the whole app, per the project’s FAQ and [issue #462](https://github.com/hfg-gmuend/openmoji/issues/462). | Yes, unmodified, with attribution. | **Supplement only**, not the core home-board style. Suggested credit: “All emojis designed by OpenMoji – the open-source emoji and icon project. License: CC BY-SA 4.0.” |
| **Project Core Universal Core** (word list, not symbols) | [CC BY-SA 4.0](https://project-core.com/communication-systems/) | The home board is original work *informed by* the 36-word list. Attribute Project Core. Do not copy a commercial layout. | Credit on the About screen and in vocabulary JSON metadata. |
| **SF Symbols** | Apple’s licence allows use in UIs of software that runs on Apple platforms; not in app icons, logos, or non-Apple products. | Chrome only (settings, lock, speak, back, add). | Not AAC pictograms, not the app icon. |
| **ARASAAC** | [CC BY-NC-SA](https://arasaac.org/terms-of-use). Commercial use excluded without written authorisation. | The app is now free and non-commercial, so a later pack *may* be possible, but it still needs a legal read (an App Store product can be argued either way). | **Do not bundle in v1.** Nice-to-have later only after legal review. |
| **Sclera** | CC Non-Commercial; [sclera.be copyright](https://www.sclera.be/en/picto/copyright) requires written consent for commercial projects. | Same caution as ARASAAC. | **Do not bundle in v1.** |

User photos are the user’s own images, stored on the device, and included in a backup file only if the user exports one. That must be stated in the privacy policy.

---

## 4. Organisation enrolment and fee waiver

Facts checked 7 December 2026 against Apple’s pages and the Australian Business Register. Apple’s review of the enrolment and waiver is a separate decision. This is not legal advice.

### Church details

| Item | Value |
|---|---|
| Legal entity name (seller) | SOUTHERN CROSS COMMUNITY CHURCH |
| ABN | 17 802 034 987, active from 20 June 2000, GST-registered from 1 July 2000, location VIC 3095 ([ABN Lookup](https://abr.business.gov.au/ABN/View?abn=17802034987)) |
| ABR entity type | **Other Unincorporated Entity** |
| Charity status | ABR states ACNC charity registration from 3 December 2012, income-tax exemption from 1 July 2000, not entitled to deductible gifts. Confirm the current [ACNC Charity Register](https://www.acnc.gov.au/charity) entry if Apple asks for documents. |
| Website | [https://www.sc.org.au](https://www.sc.org.au) (public, on the organisation’s domain) |
| Existing church privacy policy | [https://sc.org.au/privacypolicy/](https://sc.org.au/privacypolicy/) (18 December 2020) covers congregation records under the Australian Privacy Principles. It is **not** sufficient alone for the app (see §5). |
| Apple Account email | `developer@sc.org.au` (on the organisation domain, as Apple recommends) |
| D-U-N-S Number | **744647337** (provided by the church). Enrolment and fee waiver are in progress. |

### Organisation enrolment requirements (Apple)

From [Become a member](https://developer.apple.com/programs/enroll/), [Program enrollment](https://developer.apple.com/help/account/membership/program-enrollment/), [D-U-N-S Number](https://developer.apple.com/help/account/membership/D-U-N-S/), and [Enrolling in the app](https://developer.apple.com/help/account/membership/enrolling-in-the-app/):

- **Legal entity.** The organisation must be a legal entity that can enter into contracts with Apple. Apple does not accept DBAs, fictitious business names, trade names, or branches. The legal entity name is the App Store seller name.
- **D-U-N-S Number.** Required for non-government organisations, registered to the legal entity, used by Apple to verify identity, legal-entity status, and address. The church already has D-U-N-S **744647337**. Enrolment should use the exact legal name SOUTHERN CROSS COMMUNITY CHURCH.
- **Legal binding authority.** The person who enrols becomes the **Account Holder** and must have authority to bind the organisation (owner/founder, executive, senior project lead, or an employee granted that authority by a senior employee). If they are not the owner/founder, Apple asks for a reference who can confirm that authority. Prefer a church officer, not an outside developer. Use the person’s legal first and last names on the Apple Account (no aliases).
- **Work email** on the organisation’s domain — here, `developer@sc.org.au`.
- **Website** publicly available and functional, domain associated with the organisation. Social-media-only or parked pages are rejected. `www.sc.org.au` meets this on its face.
- Apple may ask for notarised or certified copies of governing documents (in Australia, often a solicitor or notary public). Identity verification in the Developer app uses government photo ID and can be done on iPhone or iPad (Alex has no Mac; the Account Holder can use a phone or iPad, or enrol on the web).

**Unincorporated-entity risk:** The ABR lists the church as an “Other Unincorporated Entity.” Apple’s D-U-N-S help gives corporations, limited partnerships, and LLCs as examples of legal entities, and a common enrolment error is “Your organization is not listed as a legal entity.” Having a D-U-N-S number means Dun & Bradstreet has a record, but Apple may still ask for documents. If that happens, respond with ABN and ACNC evidence and governing documents; do not enrol under a trading name or as an individual to work around it (an individual enrolment would show a person’s name as seller). Flag this only if Apple or D&B raises it — enrolment is already in progress.

### Nonprofit fee waiver (Australia, including churches)

From Apple’s [fee waiver page](https://developer.apple.com/help/account/membership/fee-waivers/) (footnotes taken from the official HTML, 7 December 2026) and the 3 February 2020 announcement that waivers are available in [Australia](https://developer.apple.com/news/?id=02032020a):

To be eligible, the organisation must:

1. Be a **legal entity** with status as a nonprofit organisation, accredited educational institution, or government entity. Footnote 1: “Your nonprofit organization must be officially recognized by a relevant authority in your region of operation. For example, the Internal Revenue Service in the U.S., a local register of charities in the E.U., or the Ministry of Civil Affairs in China mainland.” Apple does not name the ACNC, but ACNC charity registration is the usual official recognition of a charity in Australia. The church has been ACNC-registered since 3 December 2012, so it appears to meet that public test. Approval is **not automatic**; Apple reviews the request and may ask for documents.
2. **Not** be an individual, sole proprietor, or single-person business.
3. **Not** have signed the Paid Applications Agreement (Schedules 2 and 3), or have terminated it if previously signed.
4. **Not otherwise sell digital goods or services through any of its apps.**

The church should **select the fee waiver during enrolment** (already requested) and **must not sign the Paid Applications Agreement**. The free-app decision and the waiver rules both require no paid apps, no in-app purchases, and no other digital goods sold in the apps. Apple does not refund a membership already paid. If the waiver is approved, annual fees are waived; the Account Holder must reconfirm eligibility at each renewal (from 30 days before expiry). If the waiver is declined or later removed, the fee is US$99 / year or local currency (the AU Developer app listed **A$144.99** on 30 November 2026; confirm at checkout).

---

## 5. Build and delivery from Linux (no Mac)

The bot team cannot compile or sign iOS apps on Linux. Alex has no Mac. All Xcode work runs on GitHub-hosted macOS runners. Device testing is **TestFlight on Alex’s iPad only**. Simulator tests run in CI.

### Repository and Actions minutes

Checked 30 November 2026:

- **Public repos:** Standard GitHub-hosted runners, including macOS, are **free and unlimited**. ([Choosing the runner](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/choose-the-runner-for-a-job); [Billing and usage](https://docs.github.com/en/actions/concepts/billing-and-usage).)
- **Private repos:** GitHub Free includes **US$12 / month** of compute ([Included usage](https://docs.github.com/en/billing/reference/product-usage-included)); standard macOS is **US$0.062 / minute** ([Runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing)), about 193 macOS minutes / month.

The repo starts **public** under `alexzavadil`, which keeps macOS CI free.

### Project generation and CI

1. Author Swift sources, vocabulary JSON, and `project.yml` on Linux.
2. PR / main CI on `macos-latest` (or `xcode-27` when a pinned Xcode is needed): check out, `brew install xcodegen`, `xcodegen generate`, `xcodebuild` test on an iPad simulator with signing disabled.
3. After Apple membership is approved: on a tagged release, `fastlane` uses an App Store Connect API **Team Key** stored in GitHub Actions secrets to archive and upload a TestFlight build. ([fastlane App Store Connect API](https://docs.fastlane.tools/app-store-connect-api/).)

Do not commit `.p8` keys, certificates, or profiles. Use GitHub encrypted secrets (`APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY`, `ASC_TEAM_ID`). **Do not start signed TestFlight uploads until enrolment and the fee waiver are decided** and the API key exists.

### Privacy policy hosting

Apple’s Guideline 5.1.1 requires a privacy policy in the app and in App Store Connect, even when no data is collected.

- **Permanent home:** the privacy policy lives permanently on **GitHub Pages**, served from `docs/privacy-policy.md` in the public repo (for example `https://alexzavadil.github.io/aac-ipad-app/privacy-policy`). There is no sc.org.au mirror. The same URL goes in App Store Connect and in the app (Settings), where it is set by `PRIVACY_POLICY_URL` in `project.yml` and opens in Safari only when the user taps it. The text must state that the app collects no personal information, needs no account, has no analytics or ads, keeps custom photos and vocabulary on the device, and only shares that material if the user exports a backup file.
- **Status:** `docs/privacy-policy.md` is a **draft**. It is not final until the Product Manager supplies approved text and the church reviews it. Do not submit the URL to Apple before then.
- The existing church policy can be cross-referenced; it must not be the only policy, because it describes collection of personal information by the church.

### Later transfer to a church GitHub organisation

When the church has a GitHub organisation ready:

1. Create the organisation, add the required owners (church officer and/or Alex), and confirm billing stays on a Free plan if the repo remains public.
2. In the current repo: Settings → General → Transfer ownership. GitHub moves issues, PRs, commit history, and usually **repository** Actions secrets, environments, and Pages settings with the repo. Confirm secrets after the move; **re-create any organisation-level secrets, Teams permissions, and environment protection rules** that lived on the user account and did not travel.
3. Update clone URLs, `project.yml` homepage or marketing URLs if any, CI badges, and documentation links.
4. **GitHub Pages URL will change** (from `alexzavadil.github.io/<repo>/…` to `<org>.github.io/<repo>/…`, unless a custom domain is already set). Because the privacy policy lives permanently on Pages, update `PRIVACY_POLICY_URL` in `project.yml` and the URL in App Store Connect at transfer time, and keep the old Pages page alive or redirecting for as long as any released build links to it.
5. Re-check Actions has permission to run, and that the App Store Connect secrets still work with a test (unsigned) workflow before the next signed upload.
6. The Apple bundle ID (`org.sc.aac`) and App Store Connect record do not change when GitHub ownership changes.

---

## 6. Human-required steps

The bot team cannot do these. Signing and TestFlight wait on enrolment.

### Church Account Holder (officer with authority to bind the church)

Uses the Apple Account for `developer@sc.org.au`. Becomes Account Holder ([Roles and access](https://developer.apple.com/help/account/access/roles/)).

1. Finish **organisation enrolment** (in progress): legal name SOUTHERN CROSS COMMUNITY CHURCH, D-U-N-S 744647337, website www.sc.org.au, work email, identity check, and a reference if the Account Holder is not the founder or senior leader. Supply ABN / ACNC / governing documents if Apple asks, including if the unincorporated entity type is questioned.
2. Finish the **nonprofit fee waiver** request (in progress). Do **not** sign the Paid Applications Agreement. Do **not** pay the membership fee first if the waiver is still pending — Apple does not refund a paid year.
3. After approval: accept the Apple Developer Program License Agreement and any later updates (only the Account Holder can accept legal agreements or renew membership, including the annual waiver confirmation).
4. In App Store Connect, **request access to the App Store Connect API** (Account Holder only). ([App Store Connect API](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/).)
5. **Add Alex Zavadil as Admin** (Account Holder initially adds Admins). Admin can create app records, upload and manage TestFlight, edit metadata, submit for review, and generate Team API keys. The Account Holder should also grant Alex access to Certificates, Identifiers & Profiles if CI needs it.
6. **Create a Team API key** (Account Holder or Admin): Users and Access → Integrations → App Store Connect API → Team Keys. Use a role sufficient for builds and TestFlight (typically App Manager or Admin). Download the `.p8` **once**, note the Key ID and Issuer ID, and give them to Alex through a private channel for GitHub secrets only — never email the key in the clear, never commit it. ([Creating API Keys](https://developer.apple.com/documentation/appstoreconnectapi/creating-api-keys-for-app-store-connect-api).)
7. At release: the Account Holder or an Admin (Alex, if added) submits the app after metadata is approved. Only the Account Holder signs agreements.

### Alex

1. Confirm the public `alexzavadil` GitHub repo, and later any transfer to a church org.
2. Store the API key material as GitHub Actions secrets (the bot team will provide the secret names and a checklist).
3. Install **TestFlight** on his iPad, accept invites, and test builds — including VoiceOver and Switch Control if possible. There is no Mac-side Xcode install path.
4. Decide the remaining product items listed in §8 (branding sign-off and approving the privacy policy text; the name SC Talk and the audience are settled).
5. Approve store metadata, screenshots, and the privacy URL, then authorise submission (or submit himself once he is Admin).

### Church web / communications (person Alex nominates)

No separate church web page is needed: the privacy policy is published from the repo through GitHub Pages.

The bot team will draft metadata, screenshots, usage strings, and the privacy policy text for approval.

**Branding placeholder (until Alex confirms):** a warm, simple speech-bubble app icon, high contrast, no religious imagery. The church is credited in About, not on the icon.

---

## 7. Milestones

The first milestone is a **speaking prototype**. Later milestones can prepare credits, JSON vocabulary, and CI secrets earlier, but signed TestFlight waits on Apple membership.

| Milestone | Outcome | Notes |
|---|---|---|
| **M1 — Speaking prototype** | A tappable grid and message bar on an iPad simulator (CI) that speaks Australian English with `AVSpeechSynthesizer`. Rate/pitch can be crude. Hard-coded or early JSON words are fine. | First “it talks” demo. No Apple Developer membership required. **This is the next build target.** |
| **M2 — Vocabulary and layout** | Project Core–informed JSON board: ~36 core, eight fringe folders, ~250–300 Mulberry words, Fitzgerald colours, 4×4 / 6×6 / 8×8 presets that mask and never move cells, Credits draft. | Clinical Advisor reviews the JSON. |
| **M3 — Persistence, editing, backup, first-run** | SwiftData store, press-and-hold + optional Keychain PIN, custom photos, add personal words without moving core, Files export/import, short first-run, Guided Access help. | Photo/camera usage strings in place. |
| **M4 — Accessibility pass** | VoiceOver, Switch Control focus order, 60 pt targets, Dynamic Type, high contrast, Reduce Motion. | Verified on Alex’s iPad once TestFlight exists; otherwise checked as far as the simulator allows. |
| **M5 — TestFlight** | Signed builds via fastlane; Alex installs on his iPad and uses a real vocabulary. | Requires enrolment, waiver outcome, API key, and Alex as Admin. Bug-fix loop here. |
| **M6 — App Store** | Approved privacy policy live on GitHub Pages, final icon, free price, review submission. No Paid Applications Agreement. | Human approvals in §6. |

A usable speaking board exists at the end of M1; a shippable v1 is M6.

---

## 8. Remaining decisions and open questions

Product questions that are still open go to the **Product Manager**, except the four items Alex still needs to confirm.

### For Alex

Settled: the app name is **SC Talk**, and the audience is beginning communicators, mainly children but not babyish, usable by teens and adults, with an adult system-voice option. The privacy policy lives permanently on GitHub Pages.

1. **Branding:** sign off the speech-bubble icon (a first version is in the repo), colour palette, and the “no religious imagery” rule.
2. **Approve the privacy policy text** once the Product Manager supplies it.

### For the Product Manager

None of the earlier price, seller, repo-visibility, iPad-testing, language, grid, backup, or lock questions remain. If the Clinical Advisor’s board (size, exact words, Fitzgerald map, Mulberry for children) changes the JSON or colour map, the PM should pass that through before M2 is locked. Store-listing wording (honest scope, no medical or evangelistic claims) should be reviewed before M6.

Clinical vocabulary questions stay with the **AAC Clinical Advisor** (and a practising Australian speech pathologist before the home board is locked), as listed on the Feature Set Page. They are not blocked on Alex.

---

## 9. Sources

Checked 30 November 2026 unless noted as 7 December 2026.

- Feature set: [Free AAC App v1: Feature Set](https://cursor.com/canvas/store-1d4b9efe-f5e2-4e73-a869-3e3706ecec01/c28fb6e9-8527-41c6-bec5-fb10a52af8e2).
- Organisation: [ABN 17 802 034 987](https://abr.business.gov.au/ABN/View?abn=17802034987), [sc.org.au](https://www.sc.org.au/), [church privacy policy](https://sc.org.au/privacypolicy/).
- Apple enrolment and roles: [Become a member](https://developer.apple.com/programs/enroll/), [Program enrollment](https://developer.apple.com/help/account/membership/program-enrollment/), [D-U-N-S Number](https://developer.apple.com/help/account/membership/D-U-N-S/), [Enrolling in the app](https://developer.apple.com/help/account/membership/enrolling-in-the-app/), [Roles and access](https://developer.apple.com/help/account/access/roles/).
- Fee waiver (incl. footnote 1, read from the official page HTML on 7 December 2026): [Fee waiver](https://developer.apple.com/help/account/membership/fee-waivers/), [waiver available in Australia](https://developer.apple.com/news/?id=02032020a). AU list price if the waiver is declined: [AU Apple Developer app listing](https://apps.apple.com/au/app/apple-developer/id640199958) (A$144.99 as of 30 November 2026); [Membership details](https://developer.apple.com/programs/whats-included/) (US$99 or local currency).
- App Store Connect API: [Creating API Keys](https://developer.apple.com/documentation/appstoreconnectapi/creating-api-keys-for-app-store-connect-api), [Get started](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api/), [fastlane docs](https://docs.fastlane.tools/app-store-connect-api/).
- SwiftData and devices: [SwiftData](https://developer.apple.com/documentation/swiftdata), [iPadOS 17 newsroom](https://www.apple.com/newsroom/2023/09/ipados-17-is-now-available/), [Download iPadOS 18](https://support.apple.com/en-us/104986), [App Store support](https://developer.apple.com/support/app-store/) (7 June 2026 adoption figures).
- GitHub Actions: [Choosing the runner](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/choose-the-runner-for-a-job), [Billing and usage](https://docs.github.com/en/actions/concepts/billing-and-usage), [Included usage](https://docs.github.com/en/billing/reference/product-usage-included), [Runner pricing](https://docs.github.com/en/billing/reference/actions-runner-pricing).
- Symbol and vocabulary licences: [ARASAAC terms](https://arasaac.org/terms-of-use), [Mulberry Symbols](https://mulberrysymbols.org/), [OpenMoji FAQ](https://www.openmoji.org/faq/), [Sclera copyright](https://www.sclera.be/en/picto/copyright), [Project Core](https://project-core.com/communication-systems/), [SF Symbols HIG](https://developer.apple.com/design/human-interface-guidelines/sf-symbols).
