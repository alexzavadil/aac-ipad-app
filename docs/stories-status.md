# User story status

Stories are from the PM's v1 user stories (7 December 2026). Nothing here has been compiled or
run yet: the bot team has no Mac, so every result is **"CI pending"** until the first GitHub
Actions run, and device checks need a real iPad via TestFlight.

Legend: Done = implemented in code with unit tests; Device = needs a person with an iPad.

## US-01 Core-word home board

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Home grid visible on launch, default 6x6, no account or network | Done | `App/ContentView.swift`, `App/BoardGridView.swift`, `Models/Vocabulary.swift` (`GridPreset.default`) | `VocabularyTests.testDefaultGridIs6x6`, `testEveryDefaultCellIsFilledAndEachWordHasASeat` |
| The 36 Project Core Universal Core words, original layout | Done (layout is starter content for the Clinical Advisor) | `Resources/Vocabulary/core-board.json` | `testHomeBoardHasExactlyThe36UniversalCoreWords` |
| Each cell shows a symbol and a visible text label | **Partly.** 24 of 36 core cells have a picture (22 Mulberry, 2 OpenMoji). The other 12 are styled text-only buttons (large bold word on the Fitzgerald colour), because neither set has an unambiguous symbol. See `docs/symbol-gaps.md` | `Resources/Vocabulary/symbol-map.json` (`source`: mulberry, openmoji or text), `Resources/Assets.xcassets/mulberry/` and `openmoji/`, `WordButton` in `App/BoardGridView.swift` | `testSymbolMapCoversEveryCoreAndFringeWord`, `testVocabularySymbolNamesAndSourcesMatchTheSymbolMap`, `testEverySymbolNamedInTheVocabularyIsBundled`, `testEveryMappingSourceIsConsistent`, `testOpenMojiFillsTheAgreedGaps`, `testCoreSymbolCoverageHasNotRegressed` |
| Vocabulary loaded from bundled JSON (id, label, spoken, symbol, colour, row, column, smallest visible grid, folder) | Done | `Models/Vocabulary.swift`, `Resources/Vocabulary/*.json` | `testJSONMatchesTheSchemaShapeFromTheUserStory`, validation tests |
| Fringe folder buttons on a fixed edge (once US-07 exists) | Not in scope yet (US-07). Fringe data, symbols and colours are loaded and validated | `Resources/Vocabulary/fringe-words.json` | `testFringeListHasAboutEightFolders` |
| VoiceOver label is the word | Done (Device check) | `WordButton` `.accessibilityLabel(item.label)` | n/a (UI) |
| Switch Control can land on each cell | Native `Button`s in row-major order (Device check) | `BoardGridView` | n/a |
| Each cell at least 60x60 pt | Done by construction (`max(60, ...)`, grid scrolls instead of shrinking). Device check on iPad mini | `BoardGridView`, `BoardMetrics.minTargetSize` | `testMinimumTargetIs60Points` |
| Airplane Mode, no network calls | Done by design; CI fails if networking APIs appear in app code. Device check | `.github/workflows/ci.yml` ("Check app code uses no networking APIs") | n/a |

Also from the PM's decisions: stable positions (masking, never moving) via `visibleFrom` rules
(`testSmallerGridsHideCellsWithoutMovingThem`, `testEightByEightKeepsAllSixBySixSeatsAndLeavesTheRestFree`);
Modified Fitzgerald colours from JSON (`testEverySeatedItemUsesAKnownColourCategory`). Only the 6x6
preset is reachable in the UI until US-08 adds the preset setting.

## US-02 Tap a symbol to speak

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Tapping "want" speaks "want" with `AVSpeechSynthesizer`, no network, about one second | Done in code. **Device**: timing and Airplane Mode | `Services/SpeechService.swift`, `BoardViewModel.select` | `BoardViewModelTests.testTappingWantSpeaksWant` |
| Speak-on-select on by default | Done | `Services/AppSettings.swift` | `testSpeakOnSelectIsOnByDefault` |
| Default voice: Karen or Lee if installed, else first (best-quality) en-AU voice, else another English voice, still speaks | Done | `VoiceSelector` in `Services/SpeechService.swift` | `SpeechTests.testPrefersKarenOverOtherAustralianVoices`, `testPrefersLeeWhenKarenIsMissing`, `testUsesBestInstalledAustralianVoiceWhenNeitherKarenNorLee`, `testFallsBackToAnotherEnglishVoiceWhenNoAustralianVoice`, `testServiceStillSpeaksWithNoEnglishVoiceInstalled` |
| A second tap speaks that word; a new utterance replaces the previous | Done | `SpeechService.speak` stops before speaking | `testTappingASecondWordSpeaksThatWord`, `testServiceStopsPreviousSpeechBeforeSpeakingANewWord` |
| VoiceOver announces the word; Switch Control selects and speaks; 60 pt; no network | See US-01 rows. **Device** | | |

Personal Voice (US-19) is deliberately not implemented.

## US-03 Message bar and Speak

Layout: the message bar is at the top with Speak, Delete (last word) and Clear beside it, then the
grid, then a Settings gear at the bottom.

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Tapping I, want, more shows "I want more" in the bar | Done | `BoardViewModel.messageText`, `MessageControlsView` in `App/ContentView.swift` | `testTappingIWantMoreBuildsTheMessage` |
| Speak says the full message with the current voice, offline | Done in code. **Device**: Airplane Mode | `BoardViewModel.speakMessage`, `MessageControlsView` | `testSpeakSpeaksTheWholeMessage` |
| Tapping the message bar also speaks it (PM decision) | Done (the bar is a button with the same action as Speak) | `MessageControlsView.messageBar` | `testTappingTheMessageBarSpeaksTheMessage` (view model action) |
| Speak-on-select can be turned off in Settings; off = add only, on = speak and add | Done | `App/SettingsView.swift`, `AppSettings` (persisted in UserDefaults) | `testWithSpeakOnSelectOffTappingAddsButDoesNotSpeak`, `testWithSpeakOnSelectOnTappingSpeaksAndAdds`, `testSpeakOnSelectSettingPersists` |
| VoiceOver reads the bar; Speak labelled, at least 60x60 pt, Switch Control reachable | Done in code: bar is one labelled element ("Message: ..."), Speak, Delete, Clear each at least 60x60 pt with VoiceOver labels. Scan order is grid first, then the message controls, then Settings (`accessibilitySortPriority` 3, 2, 1). **Device**: confirm the order with VoiceOver and Switch Control | `MessageControlsView`, `ContentView.boardScreen` | `testMinimumTargetIs60Points` |
| Standard checks (Airplane Mode, no network, labels, Switch Control, 60 pt) | **Device** | | |

## US-04 Delete and clear (partly covered)

Delete last word and Clear are built because they sit next to the message bar. Not yet done from
US-04: its remaining acceptance criteria (see the PM's page), including any confirmation or undo
behaviour, haven't been reviewed against this build.

| Behaviour | Where | Tests |
|---|---|---|
| Delete removes only the last word, does not speak | `BoardViewModel.deleteLastWord` | `testDeleteRemovesOnlyTheLastWordAndDoesNotSpeak`, `testDeleteOnAnEmptyMessageDoesNothing`, `testDeleteThenSpeakSpeaksTheShortenedMessage` |
| Clear empties the bar and stops speech | `BoardViewModel.clearMessage` | `testClearEmptiesTheMessageAndStopsSpeech` |
| Both are disabled while the bar is empty | `canEdit` | `testDeleteOnAnEmptyMessageDoesNothing` |

## Other items
- About screen (`App/AboutView.swift`, from Settings): publisher, Mulberry and Project Core credit lines, version.
- Settings and About stay a plain sheet behind the gear; no PIN until US-14.
- Privacy policy link in Settings reads `SCPrivacyPolicyURL` from Info.plist, set by `PRIVACY_POLICY_URL` in `project.yml` (`AppConfigTests`). The policy text is a **draft**; not final.
- App icon: warm amber with a navy speech bubble. Target device family stays iPad only.
- Strings are in `Resources/Localizable.xcstrings`.
