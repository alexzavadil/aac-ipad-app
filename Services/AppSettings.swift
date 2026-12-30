import AVFoundation
import Foundation

/// US-22: How a user selects a vocabulary button on the board.
enum SelectionMode: String, Codable, CaseIterable, Equatable {
    /// Standard single tap (default).
    case tap
    /// Press and hold for `holdDurationSeconds` to prevent accidental brush taps.
    case hold
}

/// User settings persisted in UserDefaults (on the device only; nothing is sent anywhere).
@MainActor
final class AppSettings: ObservableObject {
    static let speakOnSelectKey = "speakOnSelect"
    static let gridPresetKey = "gridPreset"
    static let setupCompletedKey = "setupCompleted"
    static let selectedVoiceIdentifierKey = "selectedVoiceIdentifier"
    static let speechRateKey = "speechRate"
    static let speechPitchKey = "speechPitch"
    static let selectionModeKey = "selectionMode"
    static let holdDurationSecondsKey = "holdDurationSeconds"
    static let verbTensesEnabledKey = "verbTensesEnabled"
    static let appearanceModeKey = "appearanceMode"
    static let highContrastEnabledKey = "highContrastEnabled"

    static let minSpeechRate: Float = 0.15
    static let maxSpeechRate: Float = 0.75
    static let minSpeechPitch: Float = 0.75
    static let maxSpeechPitch: Float = 1.5
    nonisolated static let defaultHoldDurationSeconds: Double = 0.5
    static let minHoldDurationSeconds: Double = 0.2
    static let maxHoldDurationSeconds: Double = 2.0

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

    /// US-05: Optional chosen AVSpeechSynthesisVoice identifier. nil = automatic best Australian English voice.
    @Published var selectedVoiceIdentifier: String? {
        didSet {
            if let id = selectedVoiceIdentifier, !id.isEmpty {
                defaults.set(id, forKey: Self.selectedVoiceIdentifierKey)
            } else {
                defaults.removeObject(forKey: Self.selectedVoiceIdentifierKey)
            }
        }
    }

    /// US-06: Speech rate (default 0.45, slightly slower than system default 0.50).
    @Published var speechRate: Float {
        didSet {
            let clamped = Self.clampRate(speechRate)
            if clamped != speechRate {
                speechRate = clamped
                return
            }
            defaults.set(clamped, forKey: Self.speechRateKey)
        }
    }

    /// US-06: Speech pitch multiplier (default 1.0).
    @Published var speechPitch: Float {
        didSet {
            let clamped = Self.clampPitch(speechPitch)
            if clamped != speechPitch {
                speechPitch = clamped
                return
            }
            defaults.set(clamped, forKey: Self.speechPitchKey)
        }
    }

    /// US-22: Tap (default) or press-and-hold selection on vocabulary buttons.
    @Published var selectionMode: SelectionMode {
        didSet { defaults.set(selectionMode.rawValue, forKey: Self.selectionModeKey) }
    }

    /// Optional verb tense popup when tapping green action words (off by default).
    @Published var verbTensesEnabled: Bool {
        didSet { defaults.set(verbTensesEnabled, forKey: Self.verbTensesEnabledKey) }
    }

    /// Appearance theme: System (default), Light, or Dark.
    @Published var appearanceMode: AppearanceMode {
        didSet { defaults.set(appearanceMode.rawValue, forKey: Self.appearanceModeKey) }
    }

    /// High-contrast theme (off by default). Works in both Light and Dark modes.
    @Published var highContrastEnabled: Bool {
        didSet { defaults.set(highContrastEnabled, forKey: Self.highContrastEnabledKey) }
    }

    /// US-22: Required hold duration in seconds when `selectionMode == .hold`.
    @Published var holdDurationSeconds: Double {
        didSet {
            let clamped = Self.clampHoldDuration(holdDurationSeconds)
            if clamped != holdDurationSeconds {
                holdDurationSeconds = clamped
                return
            }
            defaults.set(clamped, forKey: Self.holdDurationSecondsKey)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.speakOnSelect = defaults.object(forKey: Self.speakOnSelectKey) as? Bool ?? true
        self.gridPreset = (defaults.string(forKey: Self.gridPresetKey)).flatMap(GridPreset.init(rawValue:)) ?? .default
        self.hasCompletedSetup = defaults.bool(forKey: Self.setupCompletedKey)
        let storedVoice = defaults.string(forKey: Self.selectedVoiceIdentifierKey)
        self.selectedVoiceIdentifier = (storedVoice?.isEmpty == false) ? storedVoice : nil
        if let storedRate = defaults.object(forKey: Self.speechRateKey) as? NSNumber {
            self.speechRate = Self.clampRate(storedRate.floatValue)
        } else {
            self.speechRate = SpeechService.defaultRate
        }
        if let storedPitch = defaults.object(forKey: Self.speechPitchKey) as? NSNumber {
            self.speechPitch = Self.clampPitch(storedPitch.floatValue)
        } else {
            self.speechPitch = SpeechService.defaultPitch
        }
        self.selectionMode = (defaults.string(forKey: Self.selectionModeKey)).flatMap(SelectionMode.init(rawValue:)) ?? .tap
        self.verbTensesEnabled = defaults.object(forKey: Self.verbTensesEnabledKey) as? Bool ?? false
        self.appearanceMode = (defaults.string(forKey: Self.appearanceModeKey)).flatMap(AppearanceMode.init(rawValue:)) ?? .system
        self.highContrastEnabled = defaults.object(forKey: Self.highContrastEnabledKey) as? Bool ?? false
        if let storedHold = defaults.object(forKey: Self.holdDurationSecondsKey) as? NSNumber {
            self.holdDurationSeconds = Self.clampHoldDuration(storedHold.doubleValue)
        } else {
            self.holdDurationSeconds = Self.defaultHoldDurationSeconds
        }
    }

    /// Finishes first-run setup with the chosen grid size.
    func completeSetup(with preset: GridPreset) {
        gridPreset = preset
        hasCompletedSetup = true
    }

    func resetSpeechRate() {
        speechRate = SpeechService.defaultRate
    }

    func resetSpeechPitch() {
        speechPitch = SpeechService.defaultPitch
    }

    static func clampRate(_ value: Float) -> Float {
        min(max(value, minSpeechRate), maxSpeechRate)
    }

    static func clampPitch(_ value: Float) -> Float {
        min(max(value, minSpeechPitch), maxSpeechPitch)
    }

    static func clampHoldDuration(_ value: Double) -> Double {
        min(max(value, minHoldDurationSeconds), maxHoldDurationSeconds)
    }
}
