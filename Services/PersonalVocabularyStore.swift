import Combine
import Foundation

/// US-15: A personal word added by a caregiver to a fringe folder (never moves core words).
struct PersonalWord: Codable, Equatable, Identifiable {
    let id: String
    /// Fringe folder id (e.g. "people", "food-and-drink"). Never "home".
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

/// US-15: Local-only persistence for personal fringe words and hidden word seats.
///
/// Bundled core words are never deleted or moved. Hiding any core or fringe word stores its id
/// in `hiddenWordIDs`, leaving a blank, non-interactive seat on the board so neighbours never shift.
@MainActor
final class PersonalVocabularyStore: ObservableObject {
    enum StoreError: Error, Equatable {
        case emptyLabel
        case coreFolderNotAllowed
    }

    private struct Snapshot: Codable {
        var personalWords: [PersonalWord]
        var hiddenWordIDs: [String]
    }

    @Published private(set) var personalWords: [PersonalWord] = []
    @Published private(set) var hiddenWordIDs: Set<String> = []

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

    func setHidden(_ hidden: Bool, for wordID: String) throws {
        if hidden {
            hiddenWordIDs.insert(wordID)
        } else {
            hiddenWordIDs.remove(wordID)
        }
        try save()
    }

    func replaceAll(personalWords: [PersonalWord], hiddenWordIDs: Set<String>) throws {
        self.personalWords = personalWords.filter { $0.folderID != CoreBoard.homeFolder }
        self.hiddenWordIDs = hiddenWordIDs
        try save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else {
            personalWords = []
            hiddenWordIDs = []
            return
        }
        personalWords = snapshot.personalWords.filter { $0.folderID != CoreBoard.homeFolder }
        hiddenWordIDs = Set(snapshot.hiddenWordIDs)
    }

    private func save() throws {
        try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
        let snapshot = Snapshot(personalWords: personalWords,
                                hiddenWordIDs: hiddenWordIDs.sorted())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL, options: .atomic)
    }
}
