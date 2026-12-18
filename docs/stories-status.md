# User story status

What is built in this repo, where it lives, and what still needs a real iPad (or CI) to check.
Updated for the 18 Dec 2026 clinical-review spec (local work; Swift not yet compiled on Linux).

Legend: **Done in code** = written and covered by unit tests (not yet run on macOS CI). **Device** = can only be verified on an iPad via TestFlight.

## US-01 Core-word home board

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Bundled JSON vocabulary, no network | Done in code | `Resources/Vocabulary/*.json`, `Models/Vocabulary.swift`, `scripts/generate_vocabulary.py` | `VocabularyTests.testBundledDataLoadsAndValidates`, CI networking check |
| Updated 8x8 layout: "something else" at R4 C4 (blue, text-only), "what" at R6 C6, "open" at R8 C6, "then" optional off default board | Done in code | `scripts/core-layout.json`, `Resources/Vocabulary/core-board.json` | `testEveryWordSitsInItsExactSeatInTheEightByEightLayout`, `testSixBySixHasSomethingElseInsteadOfOpenAndEightByEightHasAll36UniversalCoreWords` |
| Grid presets 4x4 (default, 16), 6x6 (36), 8x8 (64); masking never moves seats | Done in code | `CoreBoard.visibleItems`, `BoardGridView`, `SetupView` | `testSmallerGridsHideCellsWithoutMovingThem`, `testChangingThePresetOnlyMasksNeverMoves` |
| Modified Fitzgerald colours with `#1A1A1A` text, pink `#F5C6D4`, red `#F1948A` (7.74:1 contrast), thicker dark border on negation cells ("not", "no") | Done in code | `Resources/Vocabulary/fitzgerald-colours.json`, `BoardItem.isNegation`, `WordButton` | `testEveryColourMeetsWCAGAAContrastWithTheTextColour`, `testNegationCellsAreFlaggedForThickerDarkBorder` |
| Mulberry 3.6.1 & OpenMoji 17.0.0 (never on 36-word home board), combined group images, original colour swatches — all CC BY-SA 4.0 | Done in code | `Resources/Assets.xcassets/{mulberry,openmoji,combined,original}`, `symbol-map.json` | `testNoOpenMojiOnTheHomeBoardCore36`, `testEverySymbolNamedInTheVocabularyIsBundled` |
| Original CC BY-SA 4.0 symbols for core words (14 on 6x6 including "all", 8 on 8x8 extras; 11 abstract words deliberately kept text-only) and Church Christmas | Done in code | `scripts/build_original_symbols.py`, `Resources/Assets.xcassets/original/` | `testHomeBoardAuditMulberryOriginalAndStyledText`, `testChurchAndDescribeAndPreferenceDetails` |
| Minimum 60x60 pt cells, VoiceOver labels, Switch Control | Done in code / **Device** | `BoardMetrics.minTargetSize`, `WordButton` | `testMinimumTargetIs60Points` |

## US-02 Tap to speak & US-03 Message bar

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Speak-on-select on by default, en-AU voice (Karen/Lee preferred), rate 0.45, taps ignored while full message speaks | Done in code | `SpeechService`, `BoardViewModel` | `SpeechTests`, `BoardViewModelTests` |
| Message bar + Speak, Delete (last word), Clear; tap bar to speak; scan order grid (3) -> message bar (2) -> folder/Home bar (1.5) -> Settings (1) | Done in code / **Device** | `MessageControlsView`, `ContentView.boardScreen` | `BoardViewModelTests` |

## US-04 Delete and clear (partly covered)

Delete last word and Clear sit next to the message bar. Any confirmation or undo criteria remain to be reviewed against the full US-04 spec.

## US-07 Fringe folders and navigation

| Behaviour | Status | Where | Tests |
|---|---|---|---|
| 10 fringe folders (283 words): People, Places, Food and drink, Feelings (with "I like", "I don't like", optional "favourite"), Activities (combined toy), School, Home, Body and health, Church (21 words), Describe (38 blue words, 11 colour swatches, 14 optional) | Done in code | `docs/clinical/fringe-starter-list.csv`, `Resources/Vocabulary/fringe-words.json` | `testFringeHasTheTenAgreedFolders`, `testFringeFolderSizesMatchTheCSV`, `testChurchAndDescribeAndPreferenceDetails` |
| Folder buttons on a fixed toolbar (never take a core-word seat), with single or combined CC BY-SA 4.0 symbols | Done in code | `FolderNavigationBar` in `App/ContentView.swift` | `testVocabularySymbolNamesAndSourcesMatchTheSymbolMap` |
| After choosing a fringe word, stay on the fringe page; fixed Home button (>= 60 pt) on every fringe page returns to core board | Done in code | `BoardViewModel.select(_:FringeWord)`, `BoardViewModel.returnHome()`, `FringeGridView`, `FolderNavigationBar` | `testSelectingAFringeWordSpeaksAddsAndStaysOnTheFringePage` |
| Subfolders inside fringe pages | Deferred to v1.x | — | — |

## US-16 Custom photo replacements (local override store)

| Behaviour | Status | Where | Tests |
|---|---|---|---|
| Replace the picture on any existing core or fringe button (including feelings) with a local photo stored on device; bundled seats unchanged; reset restores bundled symbol | Done in code | `Services/CustomPhotoStore.swift`, `App/CustomPhotosView.swift`, `WordButton` | `testCustomPhotoStoreReplacesAndResetsAnyExistingButtonLocally` |
| Protected behind US-14 `EditLock` (locked by default; 2-second press-and-hold or optional 4-digit Keychain PIN; auto-locks on dismiss) | Done in code | `Services/EditLock.swift`, `App/SettingsView.swift`, `App/ContentView.swift` | `testEditLockStartsLockedAndSupportsHoldAndOptionalPIN` |
| Camera capture and adding brand-new personal buttons (remaining parts of US-16) | Not yet built | — | — |

## Other items
- About screen (`App/AboutView.swift`): publisher, Mulberry, OpenMoji (updated for combined images), combined/original symbols, Project Core (CC BY-SA 4.0), version.
- Privacy policy (`docs/privacy-policy.md`): local **draft** only (contact `developer@sc.org.au`); not published and waiting on Alex's approval.
- Key Word Sign / Auslan Signbank drawings are not bundled (licences do not permit bundling).
