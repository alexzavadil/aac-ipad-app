import Foundation
import SwiftUI
import UniformTypeIdentifiers

/// US-17: Single-file offline backup package containing settings, personal words, hidden seats,
/// and custom photos. Explicitly excludes the Keychain edit-lock PIN.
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
    let personalWords: [PersonalWord]
    let hiddenWordIDs: [String]
    /// Custom button photos keyed by button id, encoded as base64 JPEG data.
    let customPhotosBase64: [String: String]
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

    /// Restores a validated backup, replacing settings, personal words, hidden seats, and custom photos.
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

        try personalVocabulary.replaceAll(personalWords: backup.personalWords,
                                          hiddenWordIDs: Set(backup.hiddenWordIDs))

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
