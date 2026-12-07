import Foundation

/// One button on the board. Position is fixed (row/col are zero-based) so that
/// a user's motor memory of where words live never changes.
struct VocabularyItem: Codable, Equatable, Identifiable {
    let id: String
    /// Text spoken aloud.
    let word: String
    /// Text shown on the button (and read by VoiceOver).
    let label: String
    /// Optional bundled symbol image filename (e.g. a Mulberry symbol). Nil = text only.
    let symbol: String?
    let row: Int
    let col: Int
}

/// The whole board, loaded from a bundled JSON file so vocabulary is data, not code.
struct Vocabulary: Codable, Equatable {
    let version: Int
    let rows: Int
    let columns: Int
    let items: [VocabularyItem]

    static let defaultRows = 6
    static let defaultColumns = 6

    enum LoadError: Error, Equatable {
        case fileNotFound(String)
        case invalid(String)
    }

    /// Returns the item at a grid position, if any.
    func item(row: Int, col: Int) -> VocabularyItem? {
        items.first { $0.row == row && $0.col == col }
    }

    /// Human-readable problems with the data (empty means valid).
    func validationErrors() -> [String] {
        var problems: [String] = []
        var seenPositions = Set<String>()
        var seenIDs = Set<String>()
        if rows < 1 || columns < 1 { problems.append("Grid must be at least 1x1") }
        for item in items {
            if item.row < 0 || item.row >= rows || item.col < 0 || item.col >= columns {
                problems.append("\(item.id) is outside the \(rows)x\(columns) grid")
            }
            if !seenPositions.insert("\(item.row),\(item.col)").inserted {
                problems.append("\(item.id) shares a position with another item")
            }
            if !seenIDs.insert(item.id).inserted {
                problems.append("Duplicate id \(item.id)")
            }
            if item.word.trimmingCharacters(in: .whitespaces).isEmpty {
                problems.append("\(item.id) has no spoken word")
            }
        }
        return problems
    }

    static func decode(from data: Data) throws -> Vocabulary {
        let vocabulary: Vocabulary
        do {
            vocabulary = try JSONDecoder().decode(Vocabulary.self, from: data)
        } catch {
            throw LoadError.invalid(String(describing: error))
        }
        let problems = vocabulary.validationErrors()
        guard problems.isEmpty else { throw LoadError.invalid(problems.joined(separator: "; ")) }
        return vocabulary
    }

    /// Loads `vocabulary.json` from the given bundle.
    static func loadBundled(from bundle: Bundle = .main, name: String = "vocabulary") throws -> Vocabulary {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw LoadError.fileNotFound("\(name).json")
        }
        return try decode(from: Data(contentsOf: url))
    }

    /// Used only if the bundled file is missing or corrupt, so the app never shows a blank screen.
    static let empty = Vocabulary(version: 1, rows: defaultRows, columns: defaultColumns, items: [])
}
