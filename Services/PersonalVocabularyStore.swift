import Combine
import Foundation

/// US-23: A user-created subfolder nested 1 level inside an existing fringe folder (e.g. Food and drink -> Fruit).
struct PersonalSubfolder: Codable, Equatable, Identifiable {
    let id: String
    /// Parent fringe folder id (never "home" and never another subfolder).
    let parentFolderID: String
    var label: String
    var spoken: String
    /// Optional bundled Mulberry symbol name (e.g. "mulberry/fruit").
    var symbol: String?
    var source: SymbolSource

    init(id: String = "subfolder-\(UUID().uuidString.lowercased())",
         parentFolderID: String,
         label: String,
         spoken: String? = nil,
         symbol: String? = nil) {
        self.id = id
        self.parentFolderID = parentFolderID
        self.label = label
        let trimmedSpoken = (spoken ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.spoken = trimmedSpoken.isEmpty ? label : trimmedSpoken
        if let symbol, !symbol.isEmpty {
            self.symbol = symbol
            self.source = symbol.hasPrefix("mulberry/") ? .mulberry : .text
        } else {
            self.symbol = nil
            self.source = .text
        }
    }
}

/// US-15: A personal word added by a caregiver to a fringe folder or subfolder (never moves core words).
struct PersonalWord: Codable, Equatable, Identifiable {
    let id: String
    /// Fringe folder id (e.g. "people") OR subfolder id (e.g. "subfolder-..."). Never "home".
    let folderID: String
    let label: String
    let spoken: String
    /// Optional bundled Mulberry symbol name (e.g. "mulberry/dog").
    let symbol: String?
    let source: SymbolSource
    let colour: String?

    init(id: String = "personal-\(UUID().uuidString.lowercased())",
         folderID: String,
         label: String,
         spoken: String? = nil,
         symbol: String? = nil,
         colour: String? = nil) {
        self.id = id
        self.folderID = folderID
        self.label = label
        let trimmedSpoken = (spoken ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.spoken = trimmedSpoken.isEmpty ? label : trimmedSpoken
        if let symbol, !symbol.isEmpty {
            self.symbol = symbol
            self.source = symbol.hasPrefix("mulberry/") ? .mulberry : .text
        } else {
            self.symbol = nil
            self.source = .text
        }
        self.colour = colour
    }

    var asFringeWord: FringeWord {
        FringeWord(id: id,
                   label: label,
                   spoken: spoken,
                   symbol: symbol,
                   source: source,
                   colour: colour,
                   optional: false)
    }
}

/// US-15 & US-23: Local-only persistence for personal fringe words, subfolders, and hidden seats.
///
/// Bundled core words are never deleted or moved. Hiding any core word, fringe word, or subfolder
/// stores its id in `hiddenWordIDs`, leaving a blank, non-interactive seat so neighbours never shift.
@MainActor
final class PersonalVocabularyStore: ObservableObject {
    enum StoreError: Error, Equatable {
        case emptyLabel
        case coreFolderNotAllowed
        case nestedSubfolderNotAllowed
        case subfolderNotFound
    }

    private struct Snapshot: Codable {
        var personalWords: [PersonalWord]
        var hiddenWordIDs: [String]
        var subfolders: [PersonalSubfolder]

        enum CodingKeys: String, CodingKey {
            case personalWords, hiddenWordIDs, subfolders
        }

        init(personalWords: [PersonalWord], hiddenWordIDs: [String], subfolders: [PersonalSubfolder]) {
            self.personalWords = personalWords
            self.hiddenWordIDs = hiddenWordIDs
            self.subfolders = subfolders
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            personalWords = try c.decode([PersonalWord].self, forKey: .personalWords)
            hiddenWordIDs = try c.decode([String].self, forKey: .hiddenWordIDs)
            subfolders = try c.decodeIfPresent([PersonalSubfolder].self, forKey: .subfolders) ?? []
        }
    }

    @Published private(set) var personalWords: [PersonalWord] = []
    @Published private(set) var hiddenWordIDs: Set<String> = []
    @Published private(set) var subfolders: [PersonalSubfolder] = []

    let fileURL: URL
    private let fileManager: FileManager

    static func defaultFileURL(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return base.appendingPathComponent("SCTalk", isDirectory: true)
            .appendingPathComponent("personal-vocabulary.json")
    }

    init(fileURL: URL? = nil, fileManager: FileManager = .default) {
        self.fileURL = fileURL ?? PersonalVocabularyStore.defaultFileURL(fileManager: fileManager)
        self.fileManager = fileManager
        load()
    }

    func words(inFolder folderID: String) -> [PersonalWord] {
        personalWords.filter { $0.folderID == folderID }
    }

    func subfolders(inFolder parentFolderID: String) -> [PersonalSubfolder] {
        subfolders.filter { $0.parentFolderID == parentFolderID }
    }

    func subfolder(id: String) -> PersonalSubfolder? {
        subfolders.first { $0.id == id }
    }

    func isHidden(_ wordID: String) -> Bool {
        hiddenWordIDs.contains(wordID)
    }

    @discardableResult
    func addWord(folderID: String,
                 label: String,
                 spoken: String? = nil,
                 symbol: String? = nil,
                 colour: String? = nil) throws -> PersonalWord {
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLabel.isEmpty else { throw StoreError.emptyLabel }
        guard folderID != CoreBoard.homeFolder, !folderID.isEmpty else {
            throw StoreError.coreFolderNotAllowed
        }
        let word = PersonalWord(folderID: folderID,
                                label: trimmedLabel,
                                spoken: spoken,
                                symbol: symbol,
                                colour: colour)
        personalWords.append(word)
        try save()
        return word
    }

    func removePersonalWord(id: String) throws {
        personalWords.removeAll { $0.id == id }
        hiddenWordIDs.remove(id)
        try save()
    }

    // MARK: Subfolders (US-23)

    @discardableResult
    func addSubfolder(parentFolderID: String,
                      label: String,
                      spoken: String? = nil,
                      symbol: String? = nil) throws -> PersonalSubfolder {
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLabel.isEmpty else { throw StoreError.emptyLabel }
        guard parentFolderID != CoreBoard.homeFolder, !parentFolderID.isEmpty else {
            throw StoreError.coreFolderNotAllowed
        }
        // Enforce 1 level of subfolder nesting (cannot nest a subfolder inside another subfolder).
        if subfolders.contains(where: { $0.id == parentFolderID }) {
            throw StoreError.nestedSubfolderNotAllowed
        }
        let created = PersonalSubfolder(parentFolderID: parentFolderID,
                                        label: trimmedLabel,
                                        spoken: spoken,
                                        symbol: symbol)
        subfolders.append(created)
        try save()
        return created
    }

    func renameSubfolder(id: String, newLabel: String, newSpoken: String? = nil) throws {
        let trimmedLabel = newLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLabel.isEmpty else { throw StoreError.emptyLabel }
        guard let idx = subfolders.firstIndex(where: { $0.id == id }) else {
            throw StoreError.subfolderNotFound
        }
        subfolders[idx].label = trimmedLabel
        let trimmedSpoken = (newSpoken ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        subfolders[idx].spoken = trimmedSpoken.isEmpty ? trimmedLabel : trimmedSpoken
        try save()
    }

    /// Removes a subfolder and any personal words stored inside it.
    func removeSubfolder(id: String) throws {
        let removedWordIDs = personalWords.filter { $0.folderID == id }.map(\.id)
        subfolders.removeAll { $0.id == id }
        personalWords.removeAll { $0.folderID == id }
        hiddenWordIDs.remove(id)
        for wid in removedWordIDs { hiddenWordIDs.remove(wid) }
        try save()
    }

    func setHidden(_ hidden: Bool, for wordID: String) throws {
        if hidden {
            hiddenWordIDs.insert(wordID)
        } else {
            hiddenWordIDs.remove(wordID)
        }
        try save()
    }

    func replaceAll(personalWords: [PersonalWord],
                    hiddenWordIDs: Set<String>,
                    subfolders: [PersonalSubfolder] = []) throws {
        self.subfolders = subfolders.filter { $0.parentFolderID != CoreBoard.homeFolder }
        self.personalWords = personalWords.filter { $0.folderID != CoreBoard.homeFolder }
        self.hiddenWordIDs = hiddenWordIDs
        try save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            personalWords = []
            hiddenWordIDs = []
            subfolders = []
            return
        }
        subfolders = snapshot.subfolders.filter { $0.parentFolderID != CoreBoard.homeFolder }
        personalWords = snapshot.personalWords.filter { $0.folderID != CoreBoard.homeFolder }
        hiddenWordIDs = Set(snapshot.hiddenWordIDs)
    }

    private func save() throws {
        try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
        let snapshot = Snapshot(personalWords: personalWords,
                                hiddenWordIDs: hiddenWordIDs.sorted(),
                                subfolders: subfolders)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL, options: .atomic)
    }
}
