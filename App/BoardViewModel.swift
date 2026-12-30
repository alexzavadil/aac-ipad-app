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

/// Drives the home board, fringe folder navigation (US-07), custom photo overrides (US-16), and the message bar.
@MainActor
final class BoardViewModel: ObservableObject {
    /// nil if the bundled vocabulary could not be loaded.
    let data: VocabularyData?
    let settings: AppSettings
    let photos: CustomPhotoStore

    /// The grid size in use (stored in settings, 4x4 by default). Changing it only masks cells.
    var preset: GridPreset { settings.gridPreset }

    /// Words added to the message bar, in order. Duplicates are allowed.
    @Published private(set) var message: [MessageToken] = []

    /// Active fringe folder id, or nil when viewing the core home board.
    @Published private(set) var activeFolderID: String?

    private let speaker: Speaking
    private var cancellables: Set<AnyCancellable> = []

    var loadFailed: Bool { data == nil }

    // Defaults for the main actor-isolated stores are created in the body rather than as
    // default arguments: default argument expressions are evaluated in the caller's
    // (possibly nonisolated) context, which newer compilers reject.
    init(data: VocabularyData? = try? VocabularyData.loadBundled(),
         settings: AppSettings? = nil,
         photos: CustomPhotoStore? = nil,
         speaker: Speaking = SpeechService()) {
        self.data = data
        self.settings = settings ?? AppSettings()
        self.photos = photos ?? CustomPhotoStore()
        self.speaker = speaker
        // Redraw the board when a setting (such as grid size) or a custom photo changes.
        self.settings.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }.store(in: &cancellables)
        self.photos.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }.store(in: &cancellables)
    }

    // MARK: Navigation (US-07)

    var folders: [FringeFolder] {
        data?.fringe.folders ?? []
    }

    var activeFolder: FringeFolder? {
        guard let activeFolderID else { return nil }
        return folders.first { $0.id == activeFolderID }
    }

    var isOnHomeBoard: Bool { activeFolderID == nil }

    func openFolder(_ folder: FringeFolder) {
        activeFolderID = folder.id
    }

    func openFolder(id: String) {
        guard folders.contains(where: { $0.id == id }) else { return }
        activeFolderID = id
    }

    /// Fixed Home button action: returns from any fringe page to the core home board.
    func returnHome() {
        activeFolderID = nil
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
    /// While a full message is being spoken the tap is ignored (nothing is added or spoken),
    /// so it can never cut the message off. Taps work again as soon as the message ends.
    func select(_ item: BoardItem) {
        guard !speaker.isSpeakingMessage else { return }
        message.append(MessageToken(wordID: item.id, label: item.label, spoken: item.spoken))
        if settings.speakOnSelect {
            speaker.speak(item.spoken)
        }
    }

    /// A fringe word was tapped: add it to the message bar, speak if enabled, and STAY on the fringe page (US-07).
    func select(_ word: FringeWord) {
        guard !speaker.isSpeakingMessage else { return }
        message.append(MessageToken(wordID: word.id, label: word.label, spoken: word.spoken))
        if settings.speakOnSelect {
            speaker.speak(word.spoken)
        }
    }

    /// Speak the whole message.
    func speakMessage() {
        guard canSpeak else { return }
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

    func item(row: Int, column: Int) -> BoardItem? {
        data?.board.item(row: row, column: column, in: preset)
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

    /// Text colour on every cell: near-black, chosen for AA contrast on all the Fitzgerald colours.
    var textColour: Color {
        guard let rgb = data?.colours.textRGB else { return .black }
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
