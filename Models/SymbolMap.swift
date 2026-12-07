import Foundation

/// Maps each vocabulary word id to a bundled Mulberry symbol (or none).
/// Source of truth for symbol coverage; the vocabulary JSON files carry the resulting asset names.
struct SymbolMap: Codable, Equatable {
    struct Source: Codable, Equatable {
        let name: String
        let version: String
        let url: String
        let licence: String
        let credit: String
    }

    struct Mapping: Codable, Equatable {
        let label: String
        let folder: String
        /// Original Mulberry file name, or nil if there is no suitable symbol.
        let file: String?
        /// Asset catalog name, e.g. "mulberry/want", or nil for a text-only button.
        let asset: String?
        /// exact, good, weak or none.
        let quality: String
        let note: String
    }

    let schemaVersion: Int
    let status: String?
    let source: Source
    let mappings: [String: Mapping]

    static func loadBundled(from bundle: Bundle = .app) throws -> SymbolMap {
        guard let url = bundle.url(forResource: "symbol-map", withExtension: "json") else {
            throw VocabularyData.LoadError.fileNotFound("symbol-map.json")
        }
        return try JSONDecoder().decode(SymbolMap.self, from: Data(contentsOf: url))
    }
}
