import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    var photos: CustomPhotoStore?
    var vocabulary: VocabularyData?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                // TODO(US-14): these adult sections sit behind `EditLock`; until the lock exists
                // `EditLock.isUnlocked` is always true.
                if EditLock.isUnlocked {
                    Section {
                        Picker("settings.grid", selection: $settings.gridPreset) {
                            ForEach(GridPreset.allCases, id: \.self) { preset in
                                Text(preset.pickerTitle).tag(preset)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("grid-size-picker")
                    } header: {
                        Text("settings.grid")
                    } footer: {
                        Text("settings.grid.footer")
                    }

                    Section {
                        Toggle("settings.speakOnSelect", isOn: $settings.speakOnSelect)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                            .accessibilityIdentifier("speak-on-select-toggle")
                    } footer: {
                        Text("settings.speakOnSelect.footer")
                    }

                    if let photos, let vocabulary {
                        Section {
                            NavigationLink("settings.customPhotos") {
                                CustomPhotosView(vocabulary: vocabulary, photos: photos)
                            }
                            .frame(minHeight: BoardMetrics.minTargetSize)
                            .accessibilityIdentifier("custom-photos-link")
                        } footer: {
                            Text("settings.customPhotos.footer")
                        }
                    }
                } else {
                    Section {
                        Label("settings.locked", systemImage: "lock.fill")
                            .frame(minHeight: BoardMetrics.minTargetSize)
                    }
                }

                Section {
                    NavigationLink("settings.about") { AboutView() }
                        .frame(minHeight: BoardMetrics.minTargetSize)
                    if let url = AppConfig.privacyPolicyURL {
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
