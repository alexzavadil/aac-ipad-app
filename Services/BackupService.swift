import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// US-17: Single-file offline backup package containing settings, personal words, subfolders,
/// hidden seats, and custom photos. Explicitly excludes the Keychain edit-lock PIN.
struct BoardBackup: Codable, Equatable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    let exportedAt: Date
    let gridPreset: GridPreset
    let speakOnSelect: Bool
    let selectedVoiceIdentifier: String?
    let speechRate: Float
    let speechPitch: Float
    let selectionMode: SelectionMode
    let holdDurationSeconds: Double
    let verbTensesEnabled: Bool
    let appearanceMode: AppearanceMode
    let highContrastEnabled: Bool
    let subfolders: [PersonalSubfolder]
    let personalWords: [PersonalWord]
    let hiddenWordIDs: [String]
    /// Custom button photos keyed by button id, encoded as base64 JPEG data.
    let customPhotosBase64: [String: String]

    enum CodingKeys: String, CodingKey {
        case schemaVersion
        case exportedAt
        case gridPreset
        case speakOnSelect
        case selectedVoiceIdentifier
        case speechRate
        case speechPitch
        case selectionMode
        case holdDurationSeconds
        case verbTensesEnabled
        case appearanceMode
        case highContrastEnabled
        case subfolders
        case personalWords
        case hiddenWordIDs
        case customPhotosBase64
    }

    init(schemaVersion: Int,
         exportedAt: Date,
         gridPreset: GridPreset,
         speakOnSelect: Bool,
         selectedVoiceIdentifier: String?,
         speechRate: Float,
         speechPitch: Float,
         selectionMode: SelectionMode,
         holdDurationSeconds: Double,
         verbTensesEnabled: Bool = false,
         appearanceMode: AppearanceMode = .system,
         highContrastEnabled: Bool = false,
         subfolders: [PersonalSubfolder] = [],
         personalWords: [PersonalWord],
         hiddenWordIDs: [String],
         customPhotosBase64: [String: String]) {
        self.schemaVersion = schemaVersion
        self.exportedAt = exportedAt
        self.gridPreset = gridPreset
        self.speakOnSelect = speakOnSelect
        self.selectedVoiceIdentifier = selectedVoiceIdentifier
        self.speechRate = speechRate
        self.speechPitch = speechPitch
        self.selectionMode = selectionMode
        self.holdDurationSeconds = holdDurationSeconds
        self.verbTensesEnabled = verbTensesEnabled
        self.appearanceMode = appearanceMode
        self.highContrastEnabled = highContrastEnabled
        self.subfolders = subfolders
        self.personalWords = personalWords
        self.hiddenWordIDs = hiddenWordIDs
        self.customPhotosBase64 = customPhotosBase64
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        exportedAt = try c.decode(Date.self, forKey: .exportedAt)
        gridPreset = try c.decode(GridPreset.self, forKey: .gridPreset)
        speakOnSelect = try c.decode(Bool.self, forKey: .speakOnSelect)
        selectedVoiceIdentifier = try c.decodeIfPresent(String.self, forKey: .selectedVoiceIdentifier)
        speechRate = try c.decode(Float.self, forKey: .speechRate)
        speechPitch = try c.decode(Float.self, forKey: .speechPitch)
        selectionMode = try c.decode(SelectionMode.self, forKey: .selectionMode)
        holdDurationSeconds = try c.decode(Double.self, forKey: .holdDurationSeconds)
        // Older backups without newer fields decode cleanly with safe defaults.
        verbTensesEnabled = try c.decodeIfPresent(Bool.self, forKey: .verbTensesEnabled) ?? false
        appearanceMode = try c.decodeIfPresent(AppearanceMode.self, forKey: .appearanceMode) ?? .system
        highContrastEnabled = try c.decodeIfPresent(Bool.self, forKey: .highContrastEnabled) ?? false
        subfolders = try c.decodeIfPresent([PersonalSubfolder].self, forKey: .subfolders) ?? []
        personalWords = try c.decode([PersonalWord].self, forKey: .personalWords)
        hiddenWordIDs = try c.decode([String].self, forKey: .hiddenWordIDs)
        customPhotosBase64 = try c.decode([String: String].self, forKey: .customPhotosBase64)
    }
}

enum BackupError: Error, Equatable {
    case unsupportedSchemaVersion(Int)
    case invalidData
}

@MainActor
enum BackupService {
    /// Captures the current board configuration and custom photos. Never includes the Keychain PIN.
    static func createBackup(settings: AppSettings,
                             personalVocabulary: PersonalVocabularyStore,
                             photos: CustomPhotoStore,
                             exportedAt: Date = Date()) -> BoardBackup {
        let rawPhotos = photos.allPhotoData()
        var encodedPhotos: [String: String] = [:]
        for (id, data) in rawPhotos {
            encodedPhotos[id] = data.base64EncodedString()
        }
        return BoardBackup(schemaVersion: BoardBackup.currentSchemaVersion,
                           exportedAt: exportedAt,
                           gridPreset: settings.gridPreset,
                           speakOnSelect: settings.speakOnSelect,
                           selectedVoiceIdentifier: settings.selectedVoiceIdentifier,
                           speechRate: settings.speechRate,
                           speechPitch: settings.speechPitch,
                           selectionMode: settings.selectionMode,
                           holdDurationSeconds: settings.holdDurationSeconds,
                           verbTensesEnabled: settings.verbTensesEnabled,
                           appearanceMode: settings.appearanceMode,
                           highContrastEnabled: settings.highContrastEnabled,
                           subfolders: personalVocabulary.subfolders,
                           personalWords: personalVocabulary.personalWords,
                           hiddenWordIDs: personalVocabulary.hiddenWordIDs.sorted(),
                           customPhotosBase64: encodedPhotos)
    }

    static func encode(_ backup: BoardBackup) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(backup)
    }

    static func decode(_ data: Data) throws -> BoardBackup {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup: BoardBackup
        do {
            backup = try decoder.decode(BoardBackup.self, from: data)
        } catch {
            throw BackupError.invalidData
        }
        guard backup.schemaVersion <= BoardBackup.currentSchemaVersion, backup.schemaVersion >= 1 else {
            throw BackupError.unsupportedSchemaVersion(backup.schemaVersion)
        }
        return backup
    }

    /// Restores a validated backup, replacing settings, subfolders, personal words, hidden seats, and custom photos.
    /// Leaves the Keychain edit-lock PIN untouched.
    static func restore(_ backup: BoardBackup,
                        to settings: AppSettings,
                        personalVocabulary: PersonalVocabularyStore,
                        photos: CustomPhotoStore) throws {
        settings.gridPreset = backup.gridPreset
        settings.speakOnSelect = backup.speakOnSelect
        settings.selectedVoiceIdentifier = backup.selectedVoiceIdentifier
        settings.speechRate = backup.speechRate
        settings.speechPitch = backup.speechPitch
        settings.selectionMode = backup.selectionMode
        settings.holdDurationSeconds = backup.holdDurationSeconds
        settings.verbTensesEnabled = backup.verbTensesEnabled
        settings.appearanceMode = backup.appearanceMode
        settings.highContrastEnabled = backup.highContrastEnabled

        try personalVocabulary.replaceAll(personalWords: backup.personalWords,
                                          hiddenWordIDs: Set(backup.hiddenWordIDs),
                                          subfolders: backup.subfolders)

        var decodedPhotos: [String: Data] = [:]
        for (id, b64) in backup.customPhotosBase64 {
            if let data = Data(base64Encoded: b64) {
                decodedPhotos[id] = data
            }
        }
        try photos.replaceAll(with: decodedPhotos)
    }
}

/// SwiftUI FileDocument wrapper for exporting a `BoardBackup` via Files / AirDrop.
struct SCTalkBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else {
            throw BackupError.invalidData
        }
        self.data = contents
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
