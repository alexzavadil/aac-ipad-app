import Combine
import SwiftUI
import UIKit

enum BoardMetrics {
    /// Minimum touch target in points, for every vocabulary cell and primary control.
    static let minTargetSize: CGFloat = 60
    static let spacing: CGFloat = 8
    /// The home board is always laid out on the full 8x8 geometry; smaller presets mask cells.
    static let fullBoardSize = 8
    /// Border widths: negation cells ("not", "no") get a thicker dark border as a non-colour cue.
    static let standardBorderWidth: CGFloat = 2
    static let textOnlyBorderWidth: CGFloat = 3
    static let negationBorderWidth: CGFloat = 5
}

/// One word or phrase placed in the message bar (from either the core board or a fringe folder).
struct MessageToken: Equatable, Identifiable {
    let id: UUID
    let wordID: String
    let label: String
    let spoken: String

    init(wordID: String, label: String, spoken: String, id: UUID = UUID()) {
        self.id = id
        self.wordID = wordID
        self.label = label
        self.spoken = spoken
    }
}

/// Optional verb-tense selection prompt shown when `verbTensesEnabled` is on and a green verb is tapped.
struct VerbTensePrompt: Equatable, Identifiable {
    let id: String
    let baseLabel: String
    let forms: [String]
    let fromFringe: Bool
}

/// US-21: A single hit returned by offline vocabulary search.
struct VocabularySearchResult: Equatable, Identifiable {
    let id: String
    let label: String
    let spoken: String
    let symbol: String?
    let source: SymbolSource
    let colourKey: String
    let locationLabel: String
    let isNegation: Bool
}

/// Drives the home board, fringe folder & subfolder navigation (US-07, US-23), personal words & hidden seats (US-15),
/// custom photo overrides (US-16), offline search (US-21), typing keyboard, and the message bar.
@MainActor
final class BoardViewModel: ObservableObject {
    /// nil if the bundled vocabulary could not be loaded.
    let data: VocabularyData?
    let settings: AppSettings
    let photos: CustomPhotoStore
    let personalVocabulary: PersonalVocabularyStore

    /// The grid size in use (stored in settings, 4x4 by default). Changing it only masks cells.
    var preset: GridPreset { settings.gridPreset }

    /// Words added to the message bar, in order. Duplicates are allowed.
    @Published private(set) var message: [MessageToken] = []

    /// Active fringe folder id, or nil when viewing the core home board.
    @Published private(set) var activeFolderID: String?

    /// Active user-created subfolder id inside `activeFolderID`, or nil when on the folder's main page or Home.
    @Published private(set) var activeSubfolderID: String?

    /// Active verb tense options prompt when optional verb tenses are enabled.
    @Published var activeVerbPrompt: VerbTensePrompt?

    private let speaker: Speaking
    private var cancellables: Set<AnyCancellable> = []

    var loadFailed: Bool { data == nil }

    // Defaults for the main actor-isolated stores are created in the body rather than as
    // default arguments: default argument expressions are evaluated in the caller's
    // (possibly nonisolated) context, which newer compilers reject.
    init(data: VocabularyData? = try? VocabularyData.loadBundled(),
         settings: AppSettings? = nil,
         photos: CustomPhotoStore? = nil,
         personalVocabulary: PersonalVocabularyStore? = nil,
         speaker: Speaking = SpeechService()) {
        self.data = data
        self.settings = settings ?? AppSettings()
        self.photos = photos ?? CustomPhotoStore()
        self.personalVocabulary = personalVocabulary ?? PersonalVocabularyStore()
        self.speaker = speaker
        syncSpeechSettings()
        // Redraw the board when settings, custom photos, or personal vocabulary change.
        self.settings.objectWillChange.sink { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.syncSpeechSettings()
                self.objectWillChange.send()
            }
        }.store(in: &cancellables)
        self.photos.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }.store(in: &cancellables)
        self.personalVocabulary.objectWillChange.sink { [weak self] _ in
            guard let self else { return }
            // If the active subfolder was deleted, step back to its parent folder cleanly.
            if let subID = self.activeSubfolderID, self.personalVocabulary.subfolder(id: subID) == nil {
                self.activeSubfolderID = nil
            }
            self.objectWillChange.send()
        }.store(in: &cancellables)
    }

    private func syncSpeechSettings() {
        speaker.configure(voiceIdentifier: settings.selectedVoiceIdentifier,
                          rate: settings.speechRate,
                          pitch: settings.speechPitch)
    }

    func previewVoice(_ sample: String = "Hello, I am ready to talk.",
                      voiceIdentifier: String? = nil,
                      rate: Float? = nil,
                      pitch: Float? = nil) {
        speaker.speakPreview(sample,
                             voiceIdentifier: voiceIdentifier ?? settings.selectedVoiceIdentifier,
                             rate: rate ?? settings.speechRate,
                             pitch: pitch ?? settings.speechPitch)
    }

    // MARK: Navigation (US-07 & US-23)

    var folders: [FringeFolder] {
        data?.fringe.folders ?? []
    }

    var activeFolder: FringeFolder? {
        guard let activeFolderID else { return nil }
        return folders.first { $0.id == activeFolderID }
    }

    var activeSubfolder: PersonalSubfolder? {
        guard let activeSubfolderID else { return nil }
        return personalVocabulary.subfolder(id: activeSubfolderID)
    }

    var isOnHomeBoard: Bool { activeFolderID == nil }

    func openFolder(_ folder: FringeFolder) {
        activeFolderID = folder.id
        activeSubfolderID = nil
    }

    func openFolder(id: String) {
        guard folders.contains(where: { $0.id == id }) else { return }
        activeFolderID = id
        activeSubfolderID = nil
    }

    func openSubfolder(_ subfolder: PersonalSubfolder) {
        guard folders.contains(where: { $0.id == subfolder.parentFolderID }) else { return }
        activeFolderID = subfolder.parentFolderID
        activeSubfolderID = subfolder.id
    }

    /// Steps up one level: from a subfolder back to its parent fringe folder, or from a fringe folder back to Home.
    func navigateUp() {
        if activeSubfolderID != nil {
            activeSubfolderID = nil
        } else {
            activeFolderID = nil
        }
    }

    /// Fixed Home button action: returns straight to the core home board from any folder or subfolder.
    func returnHome() {
        activeSubfolderID = nil
        activeFolderID = nil
    }

    /// Subfolders created inside a fringe folder (in creation order).
    func subfolders(in folder: FringeFolder) -> [PersonalSubfolder] {
        personalVocabulary.subfolders(inFolder: folder.id)
    }

    /// All words in a fringe folder: bundled words first (in fixed order), then personal words.
    func words(in folder: FringeFolder) -> [FringeWord] {
        let personal = personalVocabulary.words(inFolder: folder.id).map(\.asFringeWord)
        return folder.words + personal
    }

    /// Personal words inside a subfolder.
    func words(in subfolder: PersonalSubfolder) -> [FringeWord] {
        personalVocabulary.words(inFolder: subfolder.id).map(\.asFringeWord)
    }

    func isWordHidden(_ wordID: String) -> Bool {
        personalVocabulary.isHidden(wordID)
    }

    // MARK: Offline Word Prediction (Typing Keyboard)

    func makeWordPredictor() -> WordPredictor {
        var boardWords: [String] = []
        if let data {
            boardWords.append(contentsOf: data.board.items.map(\.label))
            for folder in data.fringe.folders {
                boardWords.append(contentsOf: folder.words.map(\.label))
            }
        }
        let personalLabels = personalVocabulary.personalWords.map(\.label)
        return WordPredictor(boardWords: boardWords, personalWords: personalLabels)
    }

    /// Speaks typed text immediately from the Keyboard view using the selected Australian English voice/rate/pitch.
    func speakDraftText(_ rawText: String) {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        syncSpeechSettings()
        speaker.speak(trimmed, kind: .message)
    }

    // MARK: Offline Search (US-21)

    /// Searches visible core words, fringe words, personal words, and subfolder words offline without moving any buttons.
    /// Hidden words and words inside hidden subfolders are excluded from results.
    func searchWords(matching query: String) -> [VocabularySearchResult] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let data else { return [] }

        var results: [VocabularySearchResult] = []

        for item in data.board.visibleItems(in: preset) where !personalVocabulary.isHidden(item.id) {
            if trimmed.isEmpty || matches(query: trimmed, label: item.label, spoken: item.spoken) {
                results.append(VocabularySearchResult(id: item.id,
                                                      label: item.label,
                                                      spoken: item.spoken,
                                                      symbol: item.symbol,
                                                      source: item.source,
                                                      colourKey: item.colour,
                                                      locationLabel: "Home board",
                                                      isNegation: item.isNegation))
            }
        }

        for folder in data.fringe.folders {
            for word in words(in: folder) where !personalVocabulary.isHidden(word.id) {
                if trimmed.isEmpty || matches(query: trimmed, label: word.label, spoken: word.spoken) {
                    results.append(VocabularySearchResult(id: word.id,
                                                          label: word.label,
                                                          spoken: word.spoken,
                                                          symbol: word.symbol,
                                                          source: word.source,
                                                          colourKey: word.colour ?? folder.colour,
                                                          locationLabel: folder.label,
                                                          isNegation: word.isNegation))
                }
            }

            for subfolder in subfolders(in: folder) where !personalVocabulary.isHidden(subfolder.id) {
                let breadcrumb = "\(folder.label) › \(subfolder.label)"
                for word in words(in: subfolder) where !personalVocabulary.isHidden(word.id) {
                    if trimmed.isEmpty || matches(query: trimmed, label: word.label, spoken: word.spoken) {
                        results.append(VocabularySearchResult(id: word.id,
                                                              label: word.label,
                                                              spoken: word.spoken,
                                                              symbol: word.symbol,
                                                              source: word.source,
                                                              colourKey: word.colour ?? folder.colour,
                                                              locationLabel: breadcrumb,
                                                              isNegation: word.isNegation))
                    }
                }
            }
        }

        guard !trimmed.isEmpty else { return results }
        // Prefix matches first, then alphabetical.
        return results.sorted { lhs, rhs in
            let lPrefix = lhs.label.lowercased().hasPrefix(trimmed)
            let rPrefix = rhs.label.lowercased().hasPrefix(trimmed)
            if lPrefix != rPrefix { return lPrefix }
            return lhs.label.localizedCaseInsensitiveCompare(rhs.label) == .orderedAscending
        }
    }

    /// Returns true when the trimmed query already matches a visible core, fringe, subfolder, or personal button label (case-insensitive).
    func hasExactVisibleMatch(for query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data else { return true }
        for item in data.board.visibleItems(in: preset) where !personalVocabulary.isHidden(item.id) {
            if item.label.caseInsensitiveCompare(trimmed) == .orderedSame { return true }
        }
        for folder in data.fringe.folders {
            for word in words(in: folder) where !personalVocabulary.isHidden(word.id) {
                if word.label.caseInsensitiveCompare(trimmed) == .orderedSame { return true }
            }
            for subfolder in subfolders(in: folder) where !personalVocabulary.isHidden(subfolder.id) {
                for word in words(in: subfolder) where !personalVocabulary.isHidden(word.id) {
                    if word.label.caseInsensitiveCompare(trimmed) == .orderedSame { return true }
                }
            }
        }
        return false
    }

    /// Speaks (if speak-on-select is on) and appends any typed word/phrase from Search or Keyboard to the message bar.
    /// Works even when edit mode is locked.
    func speakAndAddCustomWord(_ rawWord: String) {
        let trimmed = rawWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !speaker.isSpeakingMessage else { return }
        syncSpeechSettings()
        message.append(MessageToken(wordID: "custom-\(UUID().uuidString.lowercased())",
                                    label: trimmed,
                                    spoken: trimmed))
        if settings.speakOnSelect {
            speaker.speak(trimmed)
        }
    }

    private func matches(query: String, label: String, spoken: String) -> Bool {
        label.lowercased().contains(query) || spoken.lowercased().contains(query)
    }

    // MARK: Message bar

    /// The words as shown, separated by single spaces ("I want more").
    var messageText: String {
        message.map(\.label).joined(separator: " ")
    }

    /// The text spoken by the Speak control.
    var spokenMessage: String {
        message.map(\.spoken).joined(separator: " ")
    }

    var canSpeak: Bool { !message.isEmpty }

    /// Delete and Clear are only useful when there is something in the bar.
    var canEdit: Bool { !message.isEmpty }

    // MARK: Actions

    /// A core cell was tapped: add its word to the bar, and speak it if speak-on-select is on.
    /// When optional verb tenses are enabled, tapping a green verb opens tense options instead.
    /// While a full message is being spoken the tap is ignored (nothing is added or spoken),
    /// so it can never cut the message off. Taps work again as soon as the message ends.
    func select(_ item: BoardItem) {
        guard !speaker.isSpeakingMessage else { return }
        if settings.verbTensesEnabled,
           let forms = VerbInflector.forms(for: item.label, colourKey: item.colour),
           forms.count > 1 {
            activeVerbPrompt = VerbTensePrompt(id: item.id,
                                               baseLabel: item.label,
                                               forms: forms,
                                               fromFringe: false)
            return
        }
        syncSpeechSettings()
        message.append(MessageToken(wordID: item.id, label: item.label, spoken: item.spoken))
        if settings.speakOnSelect {
            speaker.speak(item.spoken)
        }
    }

    /// A fringe or subfolder word was tapped: add it to the message bar, speak if enabled, and STAY on the page (US-07).
    /// When optional verb tenses are enabled, tapping a green verb opens tense options and returns to core once chosen.
    func select(_ word: FringeWord, in folder: FringeFolder? = nil) {
        guard !speaker.isSpeakingMessage else { return }
        let resolvedColour = word.colour ?? folder?.colour ?? ""
        if settings.verbTensesEnabled,
           let forms = VerbInflector.forms(for: word.label, colourKey: resolvedColour),
           forms.count > 1 {
            activeVerbPrompt = VerbTensePrompt(id: word.id,
                                               baseLabel: word.label,
                                               forms: forms,
                                               fromFringe: true)
            return
        }
        syncSpeechSettings()
        message.append(MessageToken(wordID: word.id, label: word.label, spoken: word.spoken))
        if settings.speakOnSelect {
            speaker.speak(word.spoken)
        }
    }

    /// Chooses a tense form from the verb-tense popup: speaks (if enabled), appends to the message bar,
    /// closes the popup, and returns to the core home board if opened from a fringe page.
    func selectVerbForm(_ form: String) {
        guard !speaker.isSpeakingMessage else { return }
        let prompt = activeVerbPrompt
        activeVerbPrompt = nil
        syncSpeechSettings()
        let tokenID = "\(prompt?.id ?? "verb")-\(form)"
        message.append(MessageToken(wordID: tokenID, label: form, spoken: form))
        if settings.speakOnSelect {
            speaker.speak(form)
        }
        if prompt?.fromFringe == true {
            returnHome()
        }
    }

    func dismissVerbPrompt() {
        activeVerbPrompt = nil
    }

    /// A search result was tapped: add it to the message bar and speak if enabled.
    func select(_ result: VocabularySearchResult) {
        guard !speaker.isSpeakingMessage else { return }
        syncSpeechSettings()
        message.append(MessageToken(wordID: result.id, label: result.label, spoken: result.spoken))
        if settings.speakOnSelect {
            speaker.speak(result.spoken)
        }
    }

    /// Speak the whole message.
    func speakMessage() {
        guard canSpeak else { return }
        syncSpeechSettings()
        speaker.speak(spokenMessage, kind: .message)
    }

    /// Removes the last word from the message bar. Does not speak.
    func deleteLastWord() {
        guard !message.isEmpty else { return }
        message.removeLast()
    }

    /// Empties the message bar and stops any speech in progress.
    func clearMessage() {
        speaker.stop()
        message.removeAll()
    }

    // MARK: Grid & appearance

    /// Returns the core item at (row, column) for the current preset, or nil if masked or hidden (US-08, US-15).
    func item(row: Int, column: Int) -> BoardItem? {
        guard let item = data?.board.item(row: row, column: column, in: preset) else { return nil }
        return personalVocabulary.isHidden(item.id) ? nil : item
    }

    func fillColour(forKey key: String) -> Color {
        guard let rgb = data?.colours.categories[key]?.rgb else {
            return Color(white: 0.9)
        }
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }

    func fillColour(for item: BoardItem) -> Color {
        fillColour(forKey: item.colour)
    }

    func fillColour(for word: FringeWord, in folder: FringeFolder) -> Color {
        fillColour(forKey: word.colour ?? folder.colour)
    }

    func fillColour(for folder: FringeFolder) -> Color {
        fillColour(forKey: folder.colour)
    }

    func customPhoto(for buttonID: String) -> UIImage? {
        photos.image(for: buttonID)
    }

    /// Text colour on every cell in standard Light mode: near-black, chosen for AA contrast on Fitzgerald colours.
    var textColour: Color {
        guard let rgb = data?.colours.textRGB else { return .black }
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
