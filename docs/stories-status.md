# User story status

Stories are from the PM's v1 user stories (7 December 2026). Nothing here has been compiled or
run yet: the bot team has no Mac, so every "Verified" column is **"CI pending"** until the first
GitHub Actions run, and device checks need a real iPad via TestFlight.

Legend: Done = implemented in code with unit tests; Device = needs a person with an iPad.

## US-01 Core-word home board

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Home grid visible on launch, default 6x6, no account or network | Done | `App/ContentView.swift`, `App/BoardGridView.swift`, `Models/Vocabulary.swift` (`GridPreset.default`) | `VocabularyTests.testDefaultGridIs6x6`, `testEveryDefaultCellIsFilledAndEachWordHasASeat` |
| The 36 Project Core Universal Core words, original layout | Done (layout is starter content for the Clinical Advisor) | `Resources/Vocabulary/core-board.json` | `testHomeBoardHasExactlyThe36UniversalCoreWords` |
| Each cell shows a Mulberry symbol and a text label | **Partly: text label done; Mulberry symbols not yet bundled.** Cells show the image automatically when an asset named `mulberry/<id>` exists | `App/BoardGridView.swift` (`WordButton`), symbol names in `core-board.json` | `testEveryCellHasLabelSpokenTextAndSymbolName` (names only) |
| Vocabulary loaded from bundled JSON (id, label, spoken, symbol, colour, row, column, smallest visible grid, folder) | Done | `Models/Vocabulary.swift`, `Resources/Vocabulary/*.json` (core board, `fringe-words.json`, `fitzgerald-colours.json`) | `testJSONMatchesTheSchemaShapeFromTheUserStory`, validation tests |
| Fringe folder buttons on a fixed edge (once US-07 exists) | Not in scope yet (US-07). Fringe data schema and starter list are loaded and validated | `Resources/Vocabulary/fringe-words.json` | `testFringeListHasAboutEightFolders` |
| VoiceOver label is the word | Done (Device check) | `WordButton` `.accessibilityLabel(item.label)` | n/a (UI) |
| Switch Control can land on each cell | Native `Button`s in row-major order (Device check) | `BoardGridView` | n/a |
| Each cell at least 60x60 pt | Done by construction (`max(60, ...)`, grid scrolls instead of shrinking). Device check on iPad mini | `BoardGridView`, `BoardMetrics.minTargetSize` | `testMinimumTargetIs60Points` |
| Airplane Mode, no network calls | Done by design; CI fails if networking APIs appear in app code. Device check | `.github/workflows/ci.yml` ("Check app code uses no networking APIs") | n/a |

Also from the PM's decisions: stable positions (masking, never moving) via `visibleFrom` rules
(`testSmallerGridsHideCellsWithoutMovingThem`, `testEightByEightKeepsAllSixBySixSeatsAndLeavesTheRestFree`);
Modified Fitzgerald colour map in JSON (`testEverySeatedItemUsesAKnownColourCategory`). Only the 6x6
preset is reachable in the UI until US-08 adds the preset setting.

## US-02 Tap a symbol to speak

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Tapping "want" speaks "want" with `AVSpeechSynthesizer`, no network, about one second | Done in code. **Device**: timing and Airplane Mode | `Services/SpeechService.swift`, `BoardViewModel.select` | `testTappingWantSpeaksWant` |
| Speak-on-select on by default | Done | `Services/AppSettings.swift` | `testSpeakOnSelectIsOnByDefault` |
| Default voice: Karen or Lee if installed, else first (best-quality) en-AU voice, else another English voice, still speaks | Done | `VoiceSelector` in `Services/SpeechService.swift` | `testPrefersKarenOverOtherAustralianVoices`, `testPrefersLeeWhenKarenIsMissing`, `testUsesBestInstalledAustralianVoiceWhenNeitherKarenNorLee`, `testFallsBackToAnotherEnglishVoiceWhenNoAustralianVoice`, `testServiceStillSpeaksWithNoEnglishVoiceInstalled` |
| A second tap speaks that word; a new utterance replaces the previous | Done | `SpeechService.speak` stops before speaking | `testTappingASecondWordSpeaksThatWord`, `testServiceStopsPreviousSpeechBeforeSpeakingANewWord` |
| VoiceOver announces the word; Switch Control selects and speaks; 60 pt; no network | See US-01 rows. **Device** | | |

Personal Voice (US-19) is deliberately not implemented.

## US-03 Message bar and Speak

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Tapping I, want, more shows "I want more" in the bar | Done | `BoardViewModel.messageText`, `MessageBarView` in `App/ContentView.swift` | `testTappingIWantMoreBuildsTheMessage` |
| Speak says the full message with the current voice, offline | Done in code. **Device**: Airplane Mode | `BoardViewModel.speakMessage`, `BottomBarView` | `testSpeakSpeaksTheWholeMessage` |
| Speak-on-select can be turned off in Settings; off = add only, on = speak and add | Done | `App/SettingsView.swift`, `AppSettings` (persisted in UserDefaults) | `testWithSpeakOnSelectOffTappingAddsButDoesNotSpeak`, `testWithSpeakOnSelectOnTappingSpeaksAndAdds`, `testSpeakOnSelectSettingPersists` |
| VoiceOver reads the bar; Speak labelled, at least 60x60 pt, Switch Control reachable | Done in code (bar is one element labelled "Message: ..."; Speak min height 60, full-width). **Device** | `MessageBarView`, `BottomBarView` | `testMinimumTargetIs60Points` |
| Standard checks (Airplane Mode, no network, labels, Switch Control, 60 pt) | **Device** | | |

Speak is disabled while the bar is empty (`testSpeakDoesNothingWhenTheMessageIsEmpty`).
Delete and Clear are US-04 and not implemented.

## Other items in this change
- About screen (`App/AboutView.swift`, reached from Settings): publisher, Mulberry and Project Core attributions, version.
- Privacy policy link in Settings reads `SCPrivacyPolicyURL` from Info.plist, set by `PRIVACY_POLICY_URL` in `project.yml` (`AppConfigTests`).
- App icon: warm amber with a navy speech bubble (`Resources/Assets.xcassets/AppIcon.appiconset`).
- Strings are in `Resources/Localizable.xcstrings`.
