# SC Talk

A free, fully offline AAC (augmentative and alternative communication) app for iPad,
published by Southern Cross Community Church. Tap a button, the iPad speaks the word
in an Australian English voice. No accounts, no network, no data collected.

> The app name (`SC Talk`), bundle id (`org.sc.aac`) and privacy policy URL all live in
> one place: the `APP_DISPLAY_NAME`, `APP_BUNDLE_ID` and `PRIVACY_POLICY_URL` settings in
> `project.yml`. Nothing else hard-codes the repository owner, so a transfer to a church
> organisation only needs the privacy URL updated (and GitHub Pages re-enabled).

Audience: beginning communicators, mainly children, with age-neutral design.

## Status
Milestone M0: skeleton app and CI.
- SwiftUI, iPadOS 17+, iPad-first (adaptive layout)
- Data-driven 6x6 board loaded from `Resources/vocabulary.json` (fixed row/column positions)
- On-device speech with `AVSpeechSynthesizer`, preferring `en-AU`
- Minimum 60pt touch targets, VoiceOver labels and hints
- Strings in a String Catalog (`Resources/Localizable.xcstrings`)
- Unit tests and GitHub Actions CI on an iPad simulator (no signing)

See [`docs/technical-plan.md`](docs/technical-plan.md) for the full plan,
[`docs/ci/README.md`](docs/ci/README.md) for CI and the (disabled) TestFlight workflow, and
[`docs/privacy-policy.md`](docs/privacy-policy.md) for the privacy policy.

## Building
The Xcode project is generated from `project.yml` and is not committed.
On a Mac with Xcode 16 or later:

```sh
brew install xcodegen
xcodegen generate
open SCTalk.xcodeproj
```

CI does the same on every push (see `.github/workflows/ci.yml`).

## Editing the vocabulary
Edit `Resources/vocabulary.json`. Each item has `id`, `word` (spoken), `label` (shown),
optional `symbol` (image filename) and a fixed zero-based `row`/`col`. Tests fail if two
items overlap or fall outside the grid.

## Licences
- **Code:** [MIT](LICENSE).
- **Symbols and other artwork are NOT covered by the MIT licence.** They keep their own
  licences. The planned symbol set, Mulberry Symbols by Steve Lee, is
  [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)
  (see https://mulberrysymbols.org); attribution is shown in the app's credits.
  Any symbols added to this repo will carry their own licence files under `Resources/Symbols/`.
