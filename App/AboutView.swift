import SwiftUI

/// Publisher, privacy summary and licence attributions.
struct AboutView: View {
    private var versionText: Text {
        let version = Bundle.app.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1"
        return Text("about.version \(version)")
    }

    var body: some View {
        List {
            section(heading: "about.publisher.heading", body: "about.publisher.body")
            section(heading: "about.symbols.heading", body: "about.symbols.body")
            section(heading: "about.openmoji.heading", body: "about.openmoji.body")
            section(heading: "about.combined.heading", body: "about.combined.body")
            section(heading: "about.vocabulary.heading", body: "about.vocabulary.body")
            Section {
                versionText.foregroundStyle(.secondary)
            }
        }
        .navigationTitle(Text("about.title"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(heading: LocalizedStringKey, body: LocalizedStringKey) -> some View {
        Section {
            Text(body)
        } header: {
            Text(heading)
        }
    }
}
