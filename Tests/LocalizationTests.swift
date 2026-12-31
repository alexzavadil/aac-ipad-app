import XCTest
@testable import SCTalk

final class LocalizationTests: XCTestCase {
    private let expectedMessageBar: [String: String] = [
        "messageBar.placeholder": "Tap words to build a message",
        "messageBar.speak": "Speak",
        "messageBar.delete": "Delete",
        "messageBar.clear": "Clear",
        "messageBar.label": "Message",
        "messageBar.empty": "Message. Empty.",
    ]

    func testMessageBarLabelsResolveToEnglish() throws {
        XCTAssertEqual(AppText.messageBarPlaceholder.string, expectedMessageBar["messageBar.placeholder"])
        XCTAssertEqual(AppText.messageBarSpeak.string, "Speak")
        XCTAssertEqual(AppText.messageBarDelete.string, "Delete")
        XCTAssertEqual(AppText.messageBarClear.string, "Clear")

        for (rawKey, expected) in expectedMessageBar {
            let key = try XCTUnwrap(AppText(rawValue: rawKey), "Missing key \(rawKey)")
            assertReadable(key.string, key: key)
            XCTAssertEqual(key.string, expected, rawKey)
            for language in ["en", "en-AU"] {
                XCTAssertEqual(AppText.loadTable(language: language)[rawKey], expected, "\(language): \(rawKey)")
            }
        }
    }

    func testEveryKeyIsBundledInEnglishAndAustralianEnglish() {
        for language in ["en", "en-AU"] {
            let table = AppText.loadTable(language: language)
            XCTAssertFalse(table.isEmpty, "Missing bundled \(language) localisation")
            XCTAssertEqual(Set(table.keys), Set(AppText.allCases.map(\.rawValue)),
                           "Bundled \(language) keys must match the app's text keys")
            for key in AppText.allCases {
                let value = table[key.rawValue]
                XCTAssertNotNil(value, "Missing \(key.rawValue) in \(language)")
                assertReadable(value ?? "", key: key)
                XCTAssertEqual(value, key.defaultValue, "\(language): \(key.rawValue)")
            }
        }
    }

    func testEveryAppTextResolvesToReadableEnglish() {
        for key in AppText.allCases {
            assertReadable(key.string, key: key)
            assertReadable(key.defaultValue, key: key)
        }
        XCTAssertEqual(Bundle.app.object(forInfoDictionaryKey: "CFBundleDevelopmentRegion") as? String, "en")
    }

    func testMissingOrInvalidTranslationsFallBackWithoutLeakingKeys() {
        for key in AppText.allCases {
            XCTAssertEqual(key.resolve(using: []), key.defaultValue)
            for invalid in ["", "   ", key.rawValue, "messageBar.unknown", "settings.open"] {
                let resolved = key.resolve(using: [[key.rawValue: invalid]])
                XCTAssertEqual(resolved, key.defaultValue)
                assertReadable(resolved, key: key)
            }
            let resolved = key.resolve(using: [[:], [key.rawValue: key.defaultValue]])
            XCTAssertEqual(resolved, key.defaultValue)
        }
    }

    /// Audits the source tree when running in the simulator, where the CI checkout is available.
    func testSourceCodeDoesNotUseRawLocalisationKeys() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        try XCTSkipUnless(FileManager.default.fileExists(atPath: root.appendingPathComponent("App").path),
                          "Source checkout is unavailable on this device")

        let prefixes = Set(AppText.allCases.compactMap { $0.rawValue.split(separator: ".").first.map(String.init) })
            .union(["messageBar", "error"])
        let literal = try NSRegularExpression(pattern: #""([A-Za-z][A-Za-z0-9]*(?:\.[A-Za-z0-9]+)+)""#)
        let directLookup = try NSRegularExpression(
            pattern: #"(?:String\(\s*localized:|NSLocalizedString\(|LocalizedStringKey\(|LocalizedStringResource\()"#)

        for directory in ["App", "Models", "Services"] {
            let url = root.appendingPathComponent(directory)
            let enumerator = try XCTUnwrap(FileManager.default.enumerator(at: url, includingPropertiesForKeys: nil))
            for case let file as URL in enumerator where file.pathExtension == "swift" {
                if file.lastPathComponent == "AppText.swift" { continue }
                let source = try String(contentsOf: file, encoding: .utf8)
                for (index, line) in source.components(separatedBy: .newlines).enumerated() {
                    let range = NSRange(line.startIndex..<line.endIndex, in: line)
                    let location = "\(file.lastPathComponent):\(index + 1)"
                    XCTAssertEqual(directLookup.numberOfMatches(in: line, range: range), 0,
                                   "Use AppText for a guaranteed fallback at \(location)")
                    for match in literal.matches(in: line, range: range) {
                        guard let r = Range(match.range(at: 1), in: line) else { continue }
                        let value = String(line[r])
                        let prefix = value.split(separator: ".").first.map(String.init) ?? ""
                        if AppText(rawValue: value) != nil || prefixes.contains(prefix) {
                            // SF Symbols may share a prefix with a localisation key.
                            if line.contains("systemName:") || line.contains("systemImage:") { continue }
                            if value.hasPrefix("org.sc.") { continue }
                            XCTFail("Raw localisation key \"\(value)\" at \(location)")
                        }
                    }
                }
            }
        }
    }

    private func assertReadable(_ value: String, key: AppText, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, key.rawValue, file: file, line: line)
        XCTAssertNotEqual(value, key.rawValue, file: file, line: line)
        XCTAssertFalse(value.contains("messageBar."), key.rawValue, file: file, line: line)
        XCTAssertTrue(key.isReadable(value), "\(key.rawValue) resolved to \(value)", file: file, line: line)
    }
}
