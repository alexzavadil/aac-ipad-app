import Foundation

/// Build-time configuration read from Info.plist (values are set in project.yml).
enum AppConfig {
    static let privacyPolicyURLKey = "SCPrivacyPolicyURL"

    /// Returns the URL only if it is a well-formed https URL.
    static func parsePrivacyPolicyURL(from info: [String: Any]?) -> URL? {
        guard let raw = info?[privacyPolicyURLKey] as? String else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed), url.scheme == "https", url.host != nil else { return nil }
        return url
    }

    /// The privacy policy page. It is only opened (in Safari) when the user taps the link.
    static var privacyPolicyURL: URL? {
        parsePrivacyPolicyURL(from: Bundle.app.infoDictionary)
    }
}
