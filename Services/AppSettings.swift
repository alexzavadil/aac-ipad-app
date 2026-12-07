import Foundation

/// User settings persisted in UserDefaults (on the device only; nothing is sent anywhere).
@MainActor
final class AppSettings: ObservableObject {
    static let speakOnSelectKey = "speakOnSelect"
    static let gridPresetKey = "gridPreset"
    static let setupCompletedKey = "setupCompleted"

    private let defaults: UserDefaults

    /// Speak each word when it is tapped. On by default for beginning communicators.
    @Published var speakOnSelect: Bool {
        didSet { defaults.set(speakOnSelect, forKey: Self.speakOnSelectKey) }
    }

    /// The grid size. Defaults to 4x4. Changing it only hides or shows cells; it never moves them.
    @Published var gridPreset: GridPreset {
        didSet { defaults.set(gridPreset.rawValue, forKey: Self.gridPresetKey) }
    }

    /// False until the first-run setup screen has been completed.
    @Published var hasCompletedSetup: Bool {
        didSet { defaults.set(hasCompletedSetup, forKey: Self.setupCompletedKey) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.speakOnSelect = defaults.object(forKey: Self.speakOnSelectKey) as? Bool ?? true
        self.gridPreset = (defaults.string(forKey: Self.gridPresetKey)).flatMap(GridPreset.init(rawValue:)) ?? .default
        self.hasCompletedSetup = defaults.bool(forKey: Self.setupCompletedKey)
    }

    /// Finishes first-run setup with the chosen grid size.
    func completeSetup(with preset: GridPreset) {
        gridPreset = preset
        hasCompletedSetup = true
    }
}
