import Foundation

/// Maps each vocabulary word id to a bundled symbol, or marks it as a styled text-only button.
/// Source of truth for coverage; the vocabulary JSON files carry the resulting asset names and `source`.
struct SymbolMap: Codable, Equatable {
    struct Source: Codable, Equatable {
        let name: String
        let version: String
        let url: String
        let licence: String
        let credit: String
    }

    struct FolderMapping: Codable, Equatable {
        let label: String
        let source: SymbolSource
        let asset: String
        let note: String
    }

    struct Mapping: Codable, Equatable {
        let label: String
        let folder: String
        /// mulberry, openmoji, combined, original, or text.
        let source: SymbolSource
        /// Original file name in that set, or nil for a text-only button.
        let file: String?
        /// Asset catalog name, e.g. "mulberry/want", "combined/toy", "original/red", or nil for text-only.
        let asset: String?
        /// exact, good, weak or none.
        let quality: String
        let note: String
    }

    let schemaVersion: Int
    let status: String?
    let sources: [String: Source]
    let folders: [String: FolderMapping]?
    let mappings: [String: Mapping]

    static let supportedSchemaVersion = 2

    static func loadBundled(from bundle: Bundle = .app) throws -> SymbolMap {
        guard let url = bundle.url(forResource: "symbol-map", withExtension: "json") else {
            throw VocabularyData.LoadError.fileNotFound("symbol-map.json")
        }
        let map = try JSONDecoder().decode(SymbolMap.self, from: Data(contentsOf: url))
        let problems = map.validationErrors()
        guard problems.isEmpty else { throw VocabularyData.LoadError.invalid(problems.joined(separator: "; ")) }
        return map
    }

    func validationErrors() -> [String] {
        var problems: [String] = []
        if schemaVersion != Self.supportedSchemaVersion {
            problems.append("Unsupported symbol-map schemaVersion \(schemaVersion)")
        }
        for key in ["mulberry", "openmoji", "combined", "original"] where sources[key] == nil {
            problems.append("Missing sources.\(key)")
        }
        let knownQuality: Set<String> = ["exact", "good", "weak", "none"]
        for (id, mapping) in mappings {
            if !knownQuality.contains(mapping.quality) {
                problems.append("\(id) has unknown quality \(mapping.quality)")
            }
            problems.append(contentsOf: mapping.source.validationErrors(id: id, symbol: mapping.asset))
            let expectsNone = mapping.source == .text
            if (mapping.quality == "none") != expectsNone {
                problems.append("\(id) quality \(mapping.quality) does not match source \(mapping.source.rawValue)")
            }
        }
        for (id, folder) in folders ?? [:] {
            problems.append(contentsOf: folder.source.validationErrors(id: "folder/\(id)", symbol: folder.asset))
        }
        return problems
    }
}
