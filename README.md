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
Milestone M0 plus the speaking prototype (US-01 to US-03); see
[`docs/stories-status.md`](docs/stories-status.md) for exactly what is done and what needs a device.
- SwiftUI, iPadOS 17+, iPad-first (adaptive layout)
- Home board from bundled JSON in `Resources/Vocabulary/` (36 core words in a 6x6 grid, fringe list, colour map)
- Message bar, Speak button, optional speak-on-select (on by default)
- On-device speech with `AVSpeechSynthesizer` (Karen or Lee, else another en-AU voice)
- Minimum 60pt touch targets, VoiceOver labels, String Catalog, About screen
- Unit tests and GitHub Actions CI on an iPad simulator (no signing, no networking APIs allowed)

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
Edit the JSON files in `Resources/Vocabulary/`; no Swift changes are needed.
- `core-board.json`: each item has `id`, `label` (shown), `spoken`, `symbol`, `source`
  (`mulberry`, `openmoji` or `text`), `colour`, zero-based `row`/`column`,
  `visibleFrom` (`4x4`, `6x6` or `8x8`) and `folder`.
  A cell visible from a smaller grid must sit inside that grid, so shrinking the grid hides
  cells but never moves them.
- `fringe-words.json`: fringe folders and their words (same `symbol` / `source` fields).
- `fitzgerald-colours.json`: colour category to hex colour.
- `symbol-map.json`: the source of truth for which picture (or styled text) each word uses.

The unit tests fail on overlapping seats, unknown colours, empty spoken text, or a `source`
that does not match the `symbol`.

## Licences and credits
- **Code:** [MIT](LICENSE).
- **Symbols and vocabulary are NOT covered by the MIT licence.** They keep their own licences.
  - **Mulberry Symbols** (bundled in `Resources/Assets.xcassets/mulberry/`, licence text in
    `Resources/Symbols/LICENSE-Mulberry.txt`): CC BY-SA 4.0. Credit line: "Mulberry Symbols by
    Steve Lee are licenced under the Creative Commons Attribution-ShareAlike 4.0 License. See
    https://mulberrysymbols.org for details." Source: https://mulberrysymbols.org
    (https://github.com/mulberrysymbols/mulberry-symbols). Symbols are converted from SVG to PDF
    unchanged in appearance; any modified symbols must also be shared under CC BY-SA 4.0.
  - **OpenMoji** (bundled in `Resources/Assets.xcassets/openmoji/`, licence text in
    `Resources/Symbols/LICENSE-OpenMoji.txt`): CC BY-SA 4.0. Official credit line, from
    https://openmoji.org/faq/: "All emojis designed by OpenMoji – the open-source emoji and icon
    project. License: CC BY-SA 4.0." Source: https://openmoji.org
    (https://github.com/hfg-gmuend/openmoji). Graphics are converted from SVG to PDF unchanged
    in appearance; any modified graphics must also be shared under CC BY-SA 4.0.
  - **Project Core Universal Core vocabulary** (the 36 core words): CC BY-SA 4.0. Credit line:
    "(c) 2026 by the Center for Literacy and Disability Studies, Department of Health Sciences,
    School of Medicine, UNC-Chapel Hill is licensed under CC BY-SA 4.0." Source:
    https://project-core.com/communication-systems/. The board layout in this app is original.
  - All three credits appear in the app under Settings > About SC Talk.
- Symbol coverage and remaining text-only words: [`docs/symbol-gaps.md`](docs/symbol-gaps.md).
