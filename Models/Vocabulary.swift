import Foundation

/// Finds the app's own bundle, wherever code runs (app, unit tests hosted by the app).
private final class BundleToken {}
extension Bundle {
    static let app = Bundle(for: BundleToken.self)
}

// MARK: - Symbol source

/// Where the picture on a button comes from. "text" means a styled text-only button (deliberate, not missing art).
enum SymbolSource: String, Codable, CaseIterable, Equatable {
    case mulberry
    case openmoji
    case combined
    case original
    case text

    /// Asset catalog prefix, or nil for a text-only button.
    var assetPrefix: String? {
        switch self {
        case .mulberry: return "mulberry/"
        case .openmoji: return "openmoji/"
        case .combined: return "combined/"
        case .original: return "original/"
        case .text: return nil
        }
    }

    /// Problems if `symbol` does not match this source (empty means OK).
    func validationErrors(id: String, symbol: String?) -> [String] {
        switch self {
        case .text:
            return symbol == nil ? [] : ["\(id) is text-only but has a symbol"]
        case .mulberry, .openmoji, .combined, .original:
            let prefix = assetPrefix!
            guard let symbol, symbol.hasPrefix(prefix) else {
                return ["\(id) source \(rawValue) does not match symbol \(symbol ?? "nil")"]
            }
            return []
        }
    }
}

// MARK: - Grid presets

/// Grid size presets. Shrinking the grid hides (masks) cells; it never moves them.
enum GridPreset: String, Codable, CaseIterable, Equatable {
    case grid4x4 = "4x4"
    case grid6x6 = "6x6"
    case grid8x8 = "8x8"

    /// Beginning communicators start with the smallest grid.
    static let `default`: GridPreset = .grid4x4

    /// Number of rows and of columns.
    var size: Int {
        switch self {
        case .grid4x4: return 4
        case .grid6x6: return 6
        case .grid8x8: return 8
        }
    }
}

// MARK: - Core board (home grid)

/// One word on the home board. Position (zero-based row/column) is fixed.
struct BoardItem: Codable, Equatable, Identifiable {
    let id: String
    /// Text shown on the button and read by VoiceOver.
    let label: String
    /// Text spoken aloud.
    let spoken: String
    /// Optional symbol name, e.g. "mulberry/want" or "openmoji/yes". Nil when `source` is `.text`.
    let symbol: String?
    /// mulberry, openmoji, combined, original, or text (a styled text-only button).
    let source: SymbolSource
    /// Key into the colour map (Modified Fitzgerald category).
    let colour: String
    let row: Int
    let column: Int
    /// Smallest grid preset in which this cell is visible.
    let visibleFrom: GridPreset
    /// "home" for the core board.
    let folder: String

    /// Negation cells ("not", "no") get a thicker dark border as a non-colour cue.
    var isNegation: Bool { colour == "red" }
}

/// A core word removed from the default 8x8 seats that remains available as an optional word (e.g. "then").
struct OptionalCoreWord: Codable, Equatable, Identifiable {
    let id: String
    let label: String
    let spoken: String
    let symbol: String?
    let source: SymbolSource
    let colour: String
    let optional: Bool?

    var isOptional: Bool { optional ?? true }
}

struct CoreBoard: Codable, Equatable {
    let schemaVersion: Int
    let status: String?
    let id: String
    let defaultPreset: GridPreset
    let items: [BoardItem]
    let optionalWords: [OptionalCoreWord]?

    static let homeFolder = "home"

    init(schemaVersion: Int,
         status: String?,
         id: String,
         defaultPreset: GridPreset,
         items: [BoardItem],
         optionalWords: [OptionalCoreWord]? = nil) {
        self.schemaVersion = schemaVersion
        self.status = status
        self.id = id
        self.defaultPreset = defaultPreset
        self.items = items
        self.optionalWords = optionalWords
    }

    /// Items visible on the home board in the given preset.
    func visibleItems(in preset: GridPreset) -> [BoardItem] {
        items.filter { $0.folder == Self.homeFolder && $0.visibleFrom.size <= preset.size }
    }

    func item(row: Int, column: Int, in preset: GridPreset) -> BoardItem? {
        guard row < preset.size, column < preset.size else { return nil }
        return visibleItems(in: preset).first { $0.row == row && $0.column == column }
    }
}

// MARK: - Fringe word list (loaded from the Clinical Advisor's CSV by scripts/generate_vocabulary.py)

struct FringeWord: Codable, Equatable, Identifiable {
    let id: String
    let label: String
    let spoken: String
    let symbol: String?
    let source: SymbolSource
    /// Overrides the folder's colour when present.
    let colour: String?
    /// True for optional words (e.g. "favourite" in Feelings, or optional Describe words).
    let optional: Bool?

    init(id: String,
         label: String,
         spoken: String,
         symbol: String?,
         source: SymbolSource,
         colour: String?,
         optional: Bool? = nil) {
        self.id = id
        self.label = label
        self.spoken = spoken
        self.symbol = symbol
        self.source = source
        self.colour = colour
        self.optional = optional
    }

    var isOptional: Bool { optional ?? false }
    var isNegation: Bool { colour == "red" }
}

struct FringeFolder: Codable, Equatable, Identifiable {
    let id: String
    let label: String
    let colour: String
    let symbol: String?
    let source: SymbolSource?
    let words: [FringeWord]

    init(id: String,
         label: String,
         colour: String,
         symbol: String? = nil,
         source: SymbolSource? = nil,
         words: [FringeWord]) {
        self.id = id
        self.label = label
        self.colour = colour
        self.symbol = symbol
        self.source = source
        self.words = words
    }
}

struct FringeList: Codable, Equatable {
    let schemaVersion: Int
    let status: String?
    let folders: [FringeFolder]
}

// MARK: - Colour map (Modified Fitzgerald categories)

/// Parses "#RRGGBB" into components in 0...1.
func parseHexColour(_ hex: String) -> (red: Double, green: Double, blue: Double)? {
    guard hex.count == 7, hex.hasPrefix("#"),
          let value = UInt32(hex.dropFirst(), radix: 16) else { return nil }
    return (Double((value >> 16) & 0xFF) / 255.0,
            Double((value >> 8) & 0xFF) / 255.0,
            Double(value & 0xFF) / 255.0)
}

/// WCAG 2.x contrast ratio (1...21) between two colours given as 0...1 components.
func contrastRatio(_ first: (red: Double, green: Double, blue: Double),
                   _ second: (red: Double, green: Double, blue: Double)) -> Double {
    func linear(_ component: Double) -> Double {
        component <= 0.03928 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
    }
    func luminance(_ c: (red: Double, green: Double, blue: Double)) -> Double {
        0.2126 * linear(c.red) + 0.7152 * linear(c.green) + 0.0722 * linear(c.blue)
    }
    let a = luminance(first), b = luminance(second)
    return (max(a, b) + 0.05) / (min(a, b) + 0.05)
}

struct ColourCategory: Codable, Equatable {
    let label: String
    /// Cell background, "#RRGGBB".
    let hex: String

    /// Components in 0...1, or nil if `hex` is not "#RRGGBB".
    var rgb: (red: Double, green: Double, blue: Double)? { parseHexColour(hex) }
}

struct ColourMap: Codable, Equatable {
    let schemaVersion: Int
    let status: String?
    /// Text colour used on every cell, "#RRGGBB" (near-black).
    let textHex: String
    let categories: [String: ColourCategory]

    var textRGB: (red: Double, green: Double, blue: Double)? { parseHexColour(textHex) }

    /// Contrast of the text colour on the given category's background, or nil if either colour is invalid.
    func textContrast(on key: String) -> Double? {
        guard let text = textRGB, let background = categories[key]?.rgb else { return nil }
        return contrastRatio(text, background)
    }
}

// MARK: - All vocabulary data

struct VocabularyData: Equatable {
    let board: CoreBoard
    let fringe: FringeList
    let colours: ColourMap

    static let supportedSchemaVersion = 1

    enum LoadError: Error, Equatable {
        case fileNotFound(String)
        case invalid(String)
    }

    static let boardFile = "core-board"
    static let fringeFile = "fringe-words"
    static let coloursFile = "fitzgerald-colours"

    static func loadBundled(from bundle: Bundle = .app) throws -> VocabularyData {
        let data = VocabularyData(
            board: try decode(CoreBoard.self, resource: boardFile, bundle: bundle),
            fringe: try decode(FringeList.self, resource: fringeFile, bundle: bundle),
            colours: try decode(ColourMap.self, resource: coloursFile, bundle: bundle))
        let problems = data.validationErrors()
        guard problems.isEmpty else { throw LoadError.invalid(problems.joined(separator: "; ")) }
        return data
    }

    private static func decode<T: Decodable>(_ type: T.Type, resource: String, bundle: Bundle) throws -> T {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            throw LoadError.fileNotFound("\(resource).json")
        }
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch {
            throw LoadError.invalid("\(resource).json: \(error)")
        }
    }

    /// Human-readable problems with the data (empty means valid).
    func validationErrors() -> [String] {
        var problems: [String] = []
        let maxSize = GridPreset.allCases.map(\.size).max() ?? 8

        for version in [board.schemaVersion, fringe.schemaVersion, colours.schemaVersion]
        where version != Self.supportedSchemaVersion {
            problems.append("Unsupported schemaVersion \(version)")
        }

        if colours.textRGB == nil {
            problems.append("Text colour has an invalid hex value \(colours.textHex)")
        }
        for (key, category) in colours.categories where category.rgb == nil {
            problems.append("Colour \(key) has an invalid hex value \(category.hex)")
        }

        var globalWordIDs = Set<String>()
        var seats = Set<String>()
        for item in board.items {
            if !globalWordIDs.insert(item.id).inserted {
                problems.append("Duplicate id \(item.id)")
            }
            if item.row < 0 || item.column < 0 || item.row >= maxSize || item.column >= maxSize {
                problems.append("\(item.id) is outside the largest grid")
            }
            // Masking, never moving: a cell visible from a smaller preset must sit inside it.
            if item.row >= item.visibleFrom.size || item.column >= item.visibleFrom.size {
                problems.append("\(item.id) is visible from \(item.visibleFrom.rawValue) but sits outside that grid")
            }
            if !seats.insert("\(item.folder):\(item.row),\(item.column)").inserted {
                problems.append("\(item.id) shares a seat with another item")
            }
            if item.spoken.trimmingCharacters(in: .whitespaces).isEmpty {
                problems.append("\(item.id) has no spoken text")
            }
            if item.label.trimmingCharacters(in: .whitespaces).isEmpty {
                problems.append("\(item.id) has no label")
            }
            if colours.categories[item.colour] == nil {
                problems.append("\(item.id) uses unknown colour \(item.colour)")
            }
            problems.append(contentsOf: item.source.validationErrors(id: item.id, symbol: item.symbol))
        }

        for word in board.optionalWords ?? [] {
            if !globalWordIDs.insert(word.id).inserted {
                problems.append("Duplicate id \(word.id)")
            }
            if word.spoken.trimmingCharacters(in: .whitespaces).isEmpty {
                problems.append("optional/\(word.id) has no spoken text")
            }
            if word.label.trimmingCharacters(in: .whitespaces).isEmpty {
                problems.append("optional/\(word.id) has no label")
            }
            if colours.categories[word.colour] == nil {
                problems.append("optional/\(word.id) uses unknown colour \(word.colour)")
            }
            problems.append(contentsOf: word.source.validationErrors(id: "optional/\(word.id)", symbol: word.symbol))
        }

        var folderIDs = Set<String>()
        for folder in fringe.folders {
            if !folderIDs.insert(folder.id).inserted { problems.append("Duplicate folder \(folder.id)") }
            if colours.categories[folder.colour] == nil {
                problems.append("Folder \(folder.id) uses unknown colour \(folder.colour)")
            }
            if let folderSource = folder.source {
                problems.append(contentsOf: folderSource.validationErrors(id: "folder/\(folder.id)", symbol: folder.symbol))
            }
            for word in folder.words {
                if !globalWordIDs.insert(word.id).inserted { problems.append("Duplicate word id \(word.id)") }
                if word.spoken.trimmingCharacters(in: .whitespaces).isEmpty {
                    problems.append("\(folder.id)/\(word.id) has no spoken text")
                }
                if let colour = word.colour, colours.categories[colour] == nil {
                    problems.append("\(folder.id)/\(word.id) uses unknown colour \(colour)")
                }
                problems.append(contentsOf: word.source.validationErrors(id: "\(folder.id)/\(word.id)", symbol: word.symbol))
            }
        }
        return problems
    }
}
