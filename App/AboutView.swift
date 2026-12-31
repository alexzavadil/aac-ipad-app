import SwiftUI

/// Publisher, privacy summary and licence attributions.
struct AboutView: View {
    private var versionText: Text {
        let version = Bundle.app.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1"
        return Text(verbatim: AppText.aboutVersionFormat.string.replacingOccurrences(of: "%@", with: version))
    }

    var body: some View {
        List {
            section(heading: .aboutPublisherHeading, body: .aboutPublisherBody)
            section(heading: .aboutSymbolsHeading, body: .aboutSymbolsBody)
            section(heading: .aboutOpenmojiHeading, body: .aboutOpenmojiBody)
            section(heading: .aboutCombinedHeading, body: .aboutCombinedBody)
            section(heading: .aboutVocabularyHeading, body: .aboutVocabularyBody)
            Section {
                versionText.foregroundStyle(.secondary)
            }
        }
        .navigationTitle(AppText.aboutTitle.text)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(heading: AppText, body: AppText) -> some View {
        Section {
            body.text
        } header: {
            heading.text
        }
    }
}
