import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var editLock: EditLock
    var photos: CustomPhotoStore?
    var vocabulary: VocabularyData?
    @Environment(\.dismiss) private var dismiss

    @State private var pinEntry = ""
    @State private var pinError = false
    @State private var newPIN = ""
    @State private var pinStatusMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                if editLock.isUnlocked {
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

                    Section {
                        HStack {
                            SecureField("settings.pin.newPlaceholder", text: $newPIN)
                                .keyboardType(.numberPad)
                                .frame(minHeight: BoardMetrics.minTargetSize)
                                .accessibilityIdentifier("new-pin-field")
                            Button("settings.pin.save") {
                                do {
                                    try editLock.setPIN(newPIN)
                                    newPIN = ""
                                    pinStatusMessage = String(localized: "settings.pin.saved")
                                } catch {
                                    pinStatusMessage = String(localized: "settings.pin.invalid")
                                }
                            }
                            .buttonStyle(.bordered)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                        }
                        if editLock.hasPIN {
                            Button("settings.pin.remove", role: .destructive) {
                                try? editLock.removePIN()
                                pinStatusMessage = String(localized: "settings.pin.removed")
                            }
                            .frame(minHeight: BoardMetrics.minTargetSize)
                        }
                        if let pinStatusMessage {
                            Text(verbatim: pinStatusMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Button("settings.lockNow") {
                            editLock.lock()
                        }
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("lock-editing-button")
                    } header: {
                        Text("settings.pin.heading")
                    } footer: {
                        Text("settings.pin.footer")
                    }
                } else {
                    Section {
                        Label("settings.locked", systemImage: "lock.fill")
                            .frame(minHeight: BoardMetrics.minTargetSize)

                        if editLock.hasPIN {
                            SecureField("settings.pin.enterPlaceholder", text: $pinEntry)
                                .keyboardType(.numberPad)
                                .frame(minHeight: BoardMetrics.minTargetSize)
                                .accessibilityIdentifier("unlock-pin-field")
                            Button("settings.pin.unlock") {
                                if editLock.unlock(pin: pinEntry) {
                                    pinEntry = ""
                                    pinError = false
                                } else {
                                    pinError = true
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                            .accessibilityIdentifier("unlock-pin-button")
                            if pinError {
                                Text("settings.pin.wrong")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        } else {
                            Text("settings.unlock.holdPrompt")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize)
                                .padding(.horizontal, 12)
                                .background(Color.accentColor.opacity(0.15))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .contentShape(Rectangle())
                                .onLongPressGesture(minimumDuration: EditLock.holdDurationSeconds) {
                                    editLock.unlockByHold()
                                }
                                .accessibilityAddTraits(.isButton)
                                .accessibilityLabel(Text("settings.unlock.holdPrompt"))
                                .accessibilityIdentifier("unlock-hold-button")
                        }
                    } footer: {
                        Text(editLock.hasPIN ? "settings.unlock.pinFooter" : "settings.unlock.holdFooter")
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
                    Button("settings.done") {
                        editLock.lock()
                        dismiss()
                    }
                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
            }
            .onDisappear {
                editLock.lock()
            }
        }
    }
}
