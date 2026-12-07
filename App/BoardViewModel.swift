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
    let preset: GridPreset

    /// Words added to the message bar, in order. Duplicates are allowed.
    @Published private(set) var message: [BoardItem] = []

    private let speaker: Speaking

    var loadFailed: Bool { data == nil }

    init(data: VocabularyData? = try? VocabularyData.loadBundled(),
         settings: AppSettings = AppSettings(),
         speaker: Speaking = SpeechService(),
         preset: GridPreset = .default) {
        self.data = data
        self.settings = settings
        self.speaker = speaker
        self.preset = preset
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
    func select(_ item: BoardItem) {
        message.append(item)
        if settings.speakOnSelect {
            speaker.speak(item.spoken)
        }
    }

    /// Speak the whole message.
    func speakMessage() {
        guard canSpeak else { return }
        speaker.speak(spokenMessage)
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
}
