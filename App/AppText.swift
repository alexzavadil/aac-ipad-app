import Foundation
import SwiftUI

/// Catalog-based UI text. SC Talk is Australian English only, so these strings are
/// resolved independently of the iPad's language and region. Every key has an
/// embedded default, guaranteeing that a raw localisation key is never displayed.
enum AppText: String, CaseIterable {
    case appTitle = "app.title"
    case boardLoadError = "board.loadError"
    case boardButtonHint = "board.button.hint"
    case messagePlaceholder = "message.placeholder"
    case messageAccessibilityEmpty = "message.accessibility.empty"
    case messageAccessibilityFormat = "message.accessibility %@"
    case speakButton = "speak.button"
    case speakHint = "speak.hint"
    case settingsButton = "settings.button"
    case settingsTitle = "settings.title"
    case settingsDone = "settings.done"
    case settingsSpeakOnSelect = "settings.speakOnSelect"
    case settingsSpeakOnSelectFooter = "settings.speakOnSelect.footer"
    case settingsPrivacy = "settings.privacy"
    case settingsAbout = "settings.about"
    case aboutTitle = "about.title"
    case aboutPublisherHeading = "about.publisher.heading"
    case aboutPublisherBody = "about.publisher.body"
    case aboutSymbolsHeading = "about.symbols.heading"
    case aboutSymbolsBody = "about.symbols.body"
    case aboutVocabularyHeading = "about.vocabulary.heading"
    case aboutVocabularyBody = "about.vocabulary.body"
    case aboutVersionFormat = "about.version %@"
    case messageHint = "message.hint"
    case deleteButton = "delete.button"
    case clearButton = "clear.button"
    case aboutOpenmojiHeading = "about.openmoji.heading"
    case aboutOpenmojiBody = "about.openmoji.body"
    case setupTitle = "setup.title"
    case setupExplanation = "setup.explanation"
    case setupOption4x4 = "setup.option.4x4"
    case setupOption6x6 = "setup.option.6x6"
    case setupOption8x8 = "setup.option.8x8"
    case setupDetail4x4 = "setup.detail.4x4"
    case setupDetail6x6 = "setup.detail.6x6"
    case setupDetail8x8 = "setup.detail.8x8"
    case setupStart = "setup.start"
    case settingsGrid = "settings.grid"
    case settingsGrid4x4 = "settings.grid.4x4"
    case settingsGrid6x6 = "settings.grid.6x6"
    case settingsGrid8x8 = "settings.grid.8x8"
    case settingsGridFooter = "settings.grid.footer"
    case settingsLocked = "settings.locked"
    case aboutCombinedHeading = "about.combined.heading"
    case aboutCombinedBody = "about.combined.body"
    case navHome = "nav.home"
    case navHomeHint = "nav.home.hint"
    case settingsCustomPhotos = "settings.customPhotos"
    case settingsCustomPhotosFooter = "settings.customPhotos.footer"
    case photosTitle = "photos.title"
    case photosChoose = "photos.choose"
    case photosReset = "photos.reset"
    case photosCustomBadge = "photos.customBadge"
    case photosHomeSection = "photos.homeSection"
    case settingsUnlockHoldPrompt = "settings.unlock.holdPrompt"
    case settingsUnlockHoldFooter = "settings.unlock.holdFooter"
    case settingsUnlockPinFooter = "settings.unlock.pinFooter"
    case settingsPinHeading = "settings.pin.heading"
    case settingsPinFooter = "settings.pin.footer"
    case settingsPinNewPlaceholder = "settings.pin.newPlaceholder"
    case settingsPinEnterPlaceholder = "settings.pin.enterPlaceholder"
    case settingsPinSave = "settings.pin.save"
    case settingsPinRemove = "settings.pin.remove"
    case settingsPinUnlock = "settings.pin.unlock"
    case settingsPinSaved = "settings.pin.saved"
    case settingsPinRemoved = "settings.pin.removed"
    case settingsPinInvalid = "settings.pin.invalid"
    case settingsPinWrong = "settings.pin.wrong"
    case settingsLockNow = "settings.lockNow"
    case messageBarPlaceholder = "messageBar.placeholder"
    case messageBarSpeak = "messageBar.speak"
    case messageBarDelete = "messageBar.delete"
    case messageBarClear = "messageBar.clear"
    case messageBarLabel = "messageBar.label"
    case messageBarEmpty = "messageBar.empty"
}

extension AppText {
    /// Embedded Australian English defaults, used if a bundled resource is missing or invalid.
    var defaultValue: String {
        switch self {
        case .appTitle: return "SC Talk"
        case .boardLoadError: return "The vocabulary could not be loaded."
        case .boardButtonHint: return "Double-tap to add this word to the message"
        case .messagePlaceholder: return "Tap words to build a message"
        case .messageAccessibilityEmpty: return "Message. Empty."
        case .messageAccessibilityFormat: return "Message: %@"
        case .speakButton: return "Speak"
        case .speakHint: return "Speaks the whole message aloud"
        case .settingsButton: return "Settings"
        case .settingsTitle: return "Settings"
        case .settingsDone: return "Done"
        case .settingsSpeakOnSelect: return "Speak each word when tapped"
        case .settingsSpeakOnSelectFooter: return "On by default. When this is off, tapping a word only adds it to the message. Tap Speak to hear the message. A word tapped while the whole message is being spoken is ignored, so the message is never cut off."
        case .settingsPrivacy: return "Privacy policy"
        case .settingsAbout: return "About SC Talk"
        case .aboutTitle: return "About"
        case .aboutPublisherHeading: return "Publisher"
        case .aboutPublisherBody: return "SC Talk is a free communication app published by Southern Cross Community Church. It has no accounts, no ads, no in-app purchases and collects no data. Everything stays on this iPad."
        case .aboutSymbolsHeading: return "Mulberry Symbols"
        case .aboutSymbolsBody: return "Mulberry Symbols by Steve Lee are licenced under the Creative Commons Attribution-ShareAlike 4.0 License. See https://mulberrysymbols.org for details."
        case .aboutVocabularyHeading: return "Core words"
        case .aboutVocabularyBody: return "The 36 core words on the home board are the Universal Core vocabulary from Project Core. © 2026 by the Center for Literacy and Disability Studies, Department of Health Sciences, School of Medicine, UNC-Chapel Hill is licensed under CC BY-SA 4.0. See https://project-core.com/communication-systems/ for details. The board layout in this app is original."
        case .aboutVersionFormat: return "Version %@"
        case .messageHint: return "Double-tap to speak the message"
        case .deleteButton: return "Delete last word"
        case .clearButton: return "Clear message"
        case .aboutOpenmojiHeading: return "OpenMoji"
        case .aboutOpenmojiBody: return "All emojis designed by OpenMoji – the open-source emoji and icon project. License: CC BY-SA 4.0 (https://openmoji.org, https://creativecommons.org/licenses/by-sa/4.0/). Selected OpenMoji graphics are also modified by combining them into group images, released under CC BY-SA 4.0."
        case .setupTitle: return "Choose a grid size"
        case .setupExplanation: return "Start small. You can change this later in Settings. A smaller grid hides some words; it never moves any word."
        case .setupOption4x4: return "4 × 4: 16 words (start here)"
        case .setupOption6x6: return "6 × 6: 36 words"
        case .setupOption8x8: return "8 × 8: 64 words"
        case .setupDetail4x4: return "Big buttons. Best for beginning communicators."
        case .setupDetail6x6: return "The core words used every day."
        case .setupDetail8x8: return "The full core board, with yes, no, please and more."
        case .setupStart: return "Start"
        case .settingsGrid: return "Grid size"
        case .settingsGrid4x4: return "4 × 4"
        case .settingsGrid6x6: return "6 × 6"
        case .settingsGrid8x8: return "8 × 8"
        case .settingsGridFooter: return "A smaller grid hides words but never moves them, so a word is always in the same place."
        case .settingsLocked: return "These settings are locked."
        case .aboutCombinedHeading: return "Combined images and colour swatches"
        case .aboutCombinedBody: return "Group button images combine Mulberry Symbols 3.6.1 (© Steve Lee) and/or OpenMoji 17.0.0 symbols (modified by combining). Original SC Talk symbols (22 core pictograms, the Church Christmas star-and-stable, and 11 Describe colour swatches) were created by Southern Cross Community Church. Both are released under CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/)."
        case .navHome: return "Home"
        case .navHomeHint: return "Returns to the core home board"
        case .settingsCustomPhotos: return "Button photos"
        case .settingsCustomPhotosFooter: return "Replace the picture on any existing button with a photo from this iPad. Photos stay on this device."
        case .photosTitle: return "Button photos"
        case .photosChoose: return "Choose photo"
        case .photosReset: return "Reset"
        case .photosCustomBadge: return "Custom photo on this device"
        case .photosHomeSection: return "Home board"
        case .settingsUnlockHoldPrompt: return "Press and hold for 2 seconds to unlock editing"
        case .settingsUnlockHoldFooter: return "Adult controls (grid size, speech setting and button photos) stay locked so the communicator cannot change them by mistake."
        case .settingsUnlockPinFooter: return "Enter your 4-digit edit PIN to unlock adult controls."
        case .settingsPinHeading: return "Edit lock PIN (optional)"
        case .settingsPinFooter: return "Set an optional 4-digit PIN stored in this iPad's Keychain, or remove it to use press-and-hold."
        case .settingsPinNewPlaceholder: return "New 4-digit PIN"
        case .settingsPinEnterPlaceholder: return "4-digit PIN"
        case .settingsPinSave: return "Save PIN"
        case .settingsPinRemove: return "Remove PIN"
        case .settingsPinUnlock: return "Unlock"
        case .settingsPinSaved: return "PIN saved on this device."
        case .settingsPinRemoved: return "PIN removed. Press and hold to unlock."
        case .settingsPinInvalid: return "Enter 4 digits (0–9)."
        case .settingsPinWrong: return "Incorrect PIN."
        case .settingsLockNow: return "Lock editing now"
        case .messageBarPlaceholder: return "Tap words to build a message"
        case .messageBarSpeak: return "Speak"
        case .messageBarDelete: return "Delete"
        case .messageBarClear: return "Clear"
        case .messageBarLabel: return "Message"
        case .messageBarEmpty: return "Message. Empty."
        }
    }

    static let bundleLanguages = ["en-AU", "en", "Base"]

    static func loadTable(language: String, bundle: Bundle = .app) -> [String: String] {
        guard let path = bundle.path(forResource: language, ofType: "lproj") else { return [:] }
        let url = URL(fileURLWithPath: path, isDirectory: true).appendingPathComponent("Localizable.strings")
        guard let data = try? Data(contentsOf: url),
              let table = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)
                as? [String: String] else {
            return [:]
        }
        return table
    }

    private static let tables: [[String: String]] = bundleLanguages.map { loadTable(language: $0) }

    func isReadable(_ value: String?) -> Bool {
        guard let value else { return false }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != rawValue else { return false }
        if trimmed.contains("messageBar.") || AppText(rawValue: trimmed) != nil { return false }
        // Reject any other identifier-style key that is accidentally stored as a value.
        if trimmed.range(of: #"^[A-Za-z][A-Za-z0-9]*(\.[A-Za-z0-9]+)+$"#, options: .regularExpression) != nil {
            return false
        }
        return true
    }

    func resolve(using tables: [[String: String]]) -> String {
        for table in tables {
            if let value = table[rawValue], isReadable(value) {
                return value
            }
        }
        return defaultValue
    }

    var string: String {
        resolve(using: Self.tables)
    }

    var text: Text {
        Text(verbatim: string)
    }
}
