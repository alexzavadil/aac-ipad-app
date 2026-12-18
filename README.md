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
- Home board from bundled JSON in `Resources/Vocabulary/`: the Clinical Advisor's core layout (4x4 = 16 words by default, 6x6 = 36, 8x8 = 64; fixed seats, presets only mask), 10 fringe folders (283 words, including Church and Describe) and the modified Fitzgerald colours
- First-run setup offers 4x4 (default), 6x6 or 8x8; stored on the device only
- Message bar, Speak button, speak-on-select (on by default; its switch is in Settings, to move behind the edit lock in US-14); a tap never cuts off a message being spoken
- On-device speech with `AVSpeechSynthesizer` (Karen or Lee, else another en-AU voice), slightly slower than the system default (rate 0.45)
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
The Clinical Advisor's CSV is the source of truth. The bundled JSON is generated from it:

```sh
python3 scripts/generate_vocabulary.py          # rewrite the generated files
python3 scripts/generate_vocabulary.py --check  # CI: fail if they are out of date
```

- `docs/clinical/fringe-starter-list.csv`: every word (core, growth and fringe), its folder and its colour.
- `scripts/core-layout.json`: the exact 8x8 seat of each of the 64 core words. `visibleFrom` is derived,
  so shrinking the grid hides cells but never moves them.
- `scripts/symbol-choices.json`: the picture (`mulberry`, `openmoji`, `combined`, `original` or `text`), quality and a note per word.
  The home board (the 36 core words) never uses OpenMoji.
- `Resources/Vocabulary/fitzgerald-colours.json`: hand-maintained colours (and the `#1A1A1A` text colour).
- Generated, do not edit: `core-board.json`, `fringe-words.json`, `symbol-map.json`, `docs/symbol-gaps.md`.
- After changing picture choices, rebuild the vector assets with `scripts/build_symbol_assets.py`
  (needs the upstream SVGs and `cairosvg`; see the script header).

The unit tests fail on overlapping seats, unknown colours, empty spoken text, a `source`
that does not match the `symbol`, a word out of its seat, or text/background contrast below WCAG AA.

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
    (https://github.com/hfg-gmuend/openmoji). Single-word OpenMoji graphics are converted from SVG to PDF unchanged in appearance; selected
    OpenMoji graphics are also modified by combining them into group images in `combined/`,
    which are released under CC BY-SA 4.0.
  - **Combined images and original colour swatches** (bundled in `Resources/Assets.xcassets/combined/`
    and `Resources/Assets.xcassets/original/`; details in `Resources/Symbols/ATTRIBUTION-Combined-and-Original.txt`):
    CC BY-SA 4.0. Group images combine Mulberry Symbols 3.6.1 and/or OpenMoji 17.0.0 symbols (modified by combining).
    Original SC Talk symbols (22 core pictograms, Church Christmas star-and-stable, and 11 Describe colour swatches) are original graphics created for SC Talk by Southern Cross Community Church.
  - **Project Core Universal Core vocabulary** (the 36 core words): CC BY-SA 4.0. Credit line:
    "(c) 2026 by the Center for Literacy and Disability Studies, Department of Health Sciences,
    School of Medicine, UNC-Chapel Hill is licensed under CC BY-SA 4.0." Source:
    https://project-core.com/communication-systems/. The board layout in this app is original.
  - All symbol and vocabulary credits appear in the app under Settings > About SC Talk.
- Symbol coverage and remaining text-only words: [`docs/symbol-gaps.md`](docs/symbol-gaps.md).
