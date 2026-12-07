import Foundation

/// User settings persisted in UserDefaults (on the device only).
@MainActor
final class AppSettings: ObservableObject {
    static let speakOnSelectKey = "speakOnSelect"

    private let defaults: UserDefaults

    /// Speak each word when it is tapped. On by default for beginning communicators.
    @Published var speakOnSelect: Bool {
        didSet { defaults.set(speakOnSelect, forKey: Self.speakOnSelectKey) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.speakOnSelect = defaults.object(forKey: Self.speakOnSelectKey) as? Bool ?? true
    }
}
