# User story status

Stories are from the PM's v1 user stories (7 December 2026). Nothing here has been compiled or
run yet: the bot team has no Mac, so every result is **"CI pending"** until the first GitHub
Actions run, and device checks need a real iPad via TestFlight.

Legend: Done = implemented in code with unit tests; Device = needs a person with an iPad.

## US-01 Core-word home board

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Home grid visible on launch, **default 4x4** (changed from 6x6 by the Clinical Advisor's brief, 7 Dec 2026), no account or network | Done | `App/ContentView.swift`, `App/BoardGridView.swift`, `Models/Vocabulary.swift` (`GridPreset.default`) | `VocabularyTests.testDefaultGridIs4x4`, `testEverySeatIsFilledInEveryPreset`, `testPresetsShowSixteenThirtySixAndSixtyFourWords` |
| The 36 Project Core Universal Core words, in the Clinical Advisor's exact layout (8x8 adds 28 more) | Done | `scripts/core-layout.json` generates `Resources/Vocabulary/core-board.json` | `testHomeBoardHasExactlyThe36UniversalCoreWords`, `testEveryWordSitsInItsExactSeatInTheEightByEightLayout`, `testSixBySixAndFourByFourAreTheTopLeftOfTheSameLayout`, `testFirstSixRowsAndColumnsAreTheSpecifiedThirtySix` |
| Each cell shows a symbol and a visible text label | **Partly, by clinical decision.** Home board (core 36): 21 Mulberry pictures, 15 styled text-only buttons (large bold word on the Fitzgerald colour, fixed seat, VoiceOver word), no OpenMoji. See `docs/symbol-gaps.md` | `Resources/Vocabulary/symbol-map.json`, `Resources/Assets.xcassets/mulberry/` and `openmoji/`, `WordButton` in `App/BoardGridView.swift` | `testHomeBoardAuditMulberryWhereGoodAndStyledTextElsewhere`, `testNoOpenMojiOnTheHomeBoardCore36`, `testMisleadingMatchesAreNotUsedOnTheHomeBoard`, `testSymbolMapCoversEveryCoreAndFringeWord`, `testEverySymbolNamedInTheVocabularyIsBundled`, `testEveryMappingSourceIsConsistent` |
| Vocabulary loaded from bundled JSON (id, label, spoken, symbol, colour, row, column, smallest visible grid, folder) | Done | `Models/Vocabulary.swift`, `Resources/Vocabulary/*.json` | `testJSONMatchesTheSchemaShapeFromTheUserStory`, validation tests |
| Fringe folder buttons on a fixed edge (once US-07 exists) | Not in scope yet (US-07). The 8 folders (221 words) are generated from the Advisor's CSV with symbols and colours, loaded and validated | `Resources/Vocabulary/fringe-words.json` | `testFringeHasTheEightAgreedFoldersAndNoChurchFolder`, `testFringeFolderSizesMatchTheCSV` |
| VoiceOver label is the word | Done (Device check) | `WordButton` `.accessibilityLabel(item.label)` | n/a (UI) |
| Switch Control can land on each cell | Native `Button`s in row-major order (Device check) | `BoardGridView` | n/a |
| Each cell at least 60x60 pt | Done by construction (`max(60, ...)`, grid scrolls instead of shrinking). Device check on iPad mini | `BoardGridView`, `BoardMetrics.minTargetSize` | `testMinimumTargetIs60Points` |
| Airplane Mode, no network calls | Done by design; CI fails if networking APIs appear in app code. Device check | `.github/workflows/ci.yml` ("Check app code uses no networking APIs") | n/a |

Also from the PM's and the Clinical Advisor's decisions:
- Stable positions (masking, never moving) via `visibleFrom`: `testSmallerGridsHideCellsWithoutMovingThem`,
  `testEveryWordKeepsItsSeatAcrossAllPresetsThatShowIt`, `testMaskedSeatsAreEmptyNotRearranged`,
  `testChangingThePresetOnlyMasksNeverMoves`.
- Colours: the Advisor's eight Fitzgerald colours with `#1A1A1A` text, WCAG AA checked
  (`testEveryColourMeetsWCAGAAContrastWithTheTextColour`, `testAdvisorColourAssignments`).
- First-run setup (`App/SetupView.swift`): offers 4x4 (selected), 6x6 or 8x8; the choice is stored in
  `UserDefaults` on the device (`AppSettings.gridPreset`, `hasCompletedSetup`). Grid size can be changed later in
  Settings. `testFirstRunStartsWith4x4AndSetupNotDone`, `testCompletingSetupStoresTheChoiceOnTheDevice`.
  The grid-size picker and the speak-on-select switch sit behind `EditLock.isUnlocked`, a TODO hook for US-14
  (always unlocked until the lock exists). US-08 (full preset settings) is therefore partly covered.

## US-02 Tap a symbol to speak

| Acceptance criterion | Status | Where | Tests |
|---|---|---|---|
| Tapping "want" speaks "want" with `AVSpeechSynthesizer`, no network, about one second | Done in code. **Device**: timing and Airplane Mode | `Services/SpeechService.swift`, `BoardViewModel.select` | `BoardViewModelTests.testTappingWantSpeaksWant` |
| Speak-on-select on by default | Done | `Services/AppSettings.swift` | `testSpeakOnSelectIsOnByDefault` |
| Default voice: Karen or Lee if installed, else first (best-quality) en-AU voice, else another English voice, still speaks | Done | `VoiceSelector` in `Services/SpeechService.swift` | `SpeechTests.testPrefersKarenOverOtherAustralianVoices`, `testPrefersLeeWhenKarenIsMissing`, `testUsesBestInstalledAustralianVoiceWhenNeitherKarenNorLee`, `testFallsBackToAnotherEnglishVoiceWhenNoAustralianVoice`, `testServiceStillSpeaksWithNoEnglishVoiceInstalled` |
| A second tap speaks that word; a new utterance replaces the previous (but a tap never cuts off a full message: it is ignored while the message is speaking) | Done | `SpeechService.speak(_:kind:)`, `BoardViewModel.select` | `testTappingASecondWordSpeaksThatWord`, `testServiceStopsPreviousSpeechBeforeSpeakingANewWord`, `testWordTapIsIgnoredWhileAMessageIsBeingSpoken`, `testTapWhileAMessageIsBeingSpokenIsIgnored`, `testLateCancelCallbackFromAReplacedMessageDoesNotClearTheNewOne` |
| Speaking rate slightly slower than the system default (0.45 vs 0.5) | Done | `SpeechService.defaultRate` | `testDefaultRateIsSlightlySlowerThanTheSystemDefault`, `testEveryUtteranceUsesTheDefaultRate` |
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
| Speak-on-select is on by default; it can be turned off in Settings, now **behind the edit lock hook** (TODO US-14); off = add only, on = speak and add | Done (lock itself is US-14) | `App/SettingsView.swift`, `Services/EditLock.swift`, `AppSettings` (persisted in UserDefaults) | `testWithSpeakOnSelectOffTappingAddsButDoesNotSpeak`, `testWithSpeakOnSelectOnTappingSpeaksAndAdds`, `testSpeakOnSelectSettingPersists` |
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
