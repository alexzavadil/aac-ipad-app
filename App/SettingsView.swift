import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("settings.speakOnSelect", isOn: $settings.speakOnSelect)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("speak-on-select-toggle")
                } footer: {
                    Text("settings.speakOnSelect.footer")
                }

                if let url = AppConfig.privacyPolicyURL {
                    Section {
                        // Opens Safari only when tapped. The app itself makes no network calls.
                        Link("settings.privacy", destination: url)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                    }
                }
            }
            .navigationTitle(Text("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("settings.done") { dismiss() }
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
            }
        }
    }
}
