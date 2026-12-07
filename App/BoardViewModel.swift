import Combine
import SwiftUI

enum BoardMetrics {
    /// Minimum touch target in points, for every vocabulary cell and primary control.
    static let minTargetSize: CGFloat = 60
    static let spacing: CGFloat = 8
}

/// Drives the home board and the message bar.
@MainActor
final class BoardViewModel: ObservableObject {
    /// nil if the bundled vocabulary could not be loaded.
    let data: VocabularyData?
    let settings: AppSettings

    /// The grid size in use (stored in settings, 4x4 by default). Changing it only masks cells.
    var preset: GridPreset { settings.gridPreset }

    /// Words added to the message bar, in order. Duplicates are allowed.
    @Published private(set) var message: [BoardItem] = []

    private let speaker: Speaking
    private var settingsChange: AnyCancellable?

    var loadFailed: Bool { data == nil }

    init(data: VocabularyData? = try? VocabularyData.loadBundled(),
         settings: AppSettings = AppSettings(),
         speaker: Speaking = SpeechService()) {
        self.data = data
        self.settings = settings
        self.speaker = speaker
        // Redraw the board when a setting (such as the grid size) changes.
        settingsChange = settings.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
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

    /// A cell was tapped: add its word to the bar, and speak it if speak-on-select is on.
    /// While a full message is being spoken the tap is ignored (nothing is added or spoken),
    /// so it can never cut the message off. Taps work again as soon as the message ends.
    func select(_ item: BoardItem) {
        guard !speaker.isSpeakingMessage else { return }
        message.append(item)
        if settings.speakOnSelect {
            speaker.speak(item.spoken)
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

    // MARK: Grid

    func item(row: Int, column: Int) -> BoardItem? {
        data?.board.item(row: row, column: column, in: preset)
    }

    func fillColour(for item: BoardItem) -> Color {
        guard let rgb = data?.colours.categories[item.colour]?.rgb else {
            return Color(white: 0.9)
        }
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }

    /// Text colour on every cell: near-black, chosen for AA contrast on all the Fitzgerald colours.
    var textColour: Color {
        guard let rgb = data?.colours.textRGB else { return .black }
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
