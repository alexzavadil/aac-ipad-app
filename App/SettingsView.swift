import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var editLock: EditLock
    var photos: CustomPhotoStore?
    var personalVocabulary: PersonalVocabularyStore?
    var vocabulary: VocabularyData?
    var onPreviewVoice: ((String, String?, Float, Float) -> Void)?
    @Environment(\.dismiss) private var dismiss

    @State private var pinEntry = ""
    @State private var pinError = false
    @State private var newPIN = ""
    @State private var pinStatusMessage: String?

    // US-17 Backup & Restore state
    @State private var exportDocument: SCTalkBackupDocument?
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var pendingImportBackup: BoardBackup?
    @State private var backupStatusMessage: String?

    // US-13 Re-open guided setup
    @State private var showingGuidedSetup = false

    var body: some View {
        NavigationStack {
            Form {
                if editLock.isUnlocked {
                    // US-08 Grid preset
                    Section {
                        Picker(AppText.settingsGrid.string, selection: $settings.gridPreset) {
                            ForEach(GridPreset.allCases, id: \.self) { preset in
                                Text(preset.pickerTitle).tag(preset)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("grid-size-picker")
                    } header: {
                        AppText.settingsGrid.text
                    } footer: {
                        AppText.settingsGridFooter.text
                    }

                    // US-05 & US-06 Voice, rate and pitch + Speak on select
                    Section {
                        NavigationLink("Voice, rate & pitch") {
                            VoiceSettingsView(settings: settings) { sample, voiceID, rate, pitch in
                                onPreviewVoice?(sample, voiceID, rate, pitch)
                            }
                        }
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("voice-settings-link")

                        Toggle(AppText.settingsSpeakOnSelect.string, isOn: $settings.speakOnSelect)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                            .accessibilityIdentifier("speak-on-select-toggle")

                        Toggle("Verb tense options", isOn: $settings.verbTensesEnabled)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                            .accessibilityIdentifier("verb-tenses-toggle")
                    } header: {
                        Text("Speech & word forms")
                    } footer: {
                        Text("Verb tense options are off by default. When on, tapping a green action word opens choices such as go, goes, going, went.")
                    }

                    // US-22 Tap or press-and-hold selection
                    Section {
                        Picker("Button selection", selection: $settings.selectionMode) {
                            Text("Tap (default)").tag(SelectionMode.tap)
                            Text("Press and hold").tag(SelectionMode.hold)
                        }
                        .pickerStyle(.segmented)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("selection-mode-picker")

                        if settings.selectionMode == .hold {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Hold duration")
                                    Spacer()
                                    Text(String(format: "%.1f s", settings.holdDurationSeconds))
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                                Slider(value: $settings.holdDurationSeconds,
                                       in: AppSettings.minHoldDurationSeconds...AppSettings.maxHoldDurationSeconds,
                                       step: 0.1)
                                    .frame(minHeight: BoardMetrics.minTargetSize)
                                    .accessibilityLabel("Hold duration")
                                    .accessibilityIdentifier("hold-duration-slider")
                            }
                        }
                    } header: {
                        Text("Touch access")
                    } footer: {
                        Text("Press and hold helps prevent accidental taps. VoiceOver, Switch Control, and iOS Touch Accommodations continue to work.")
                    }

                    // Appearance & High-Contrast themes
                    Section {
                        Picker("Appearance", selection: $settings.appearanceMode) {
                            ForEach(AppearanceMode.allCases, id: \.self) { mode in
                                Text(verbatim: mode.displayTitle).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("appearance-mode-picker")

                        Toggle("High contrast", isOn: $settings.highContrastEnabled)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                            .accessibilityIdentifier("high-contrast-toggle")
                    } header: {
                        Text("Appearance & contrast")
                    } footer: {
                        Text("Dark mode keeps black-line symbols on a clean white badge so they stay easy to see. High contrast adds thicker borders and stronger text contrast while keeping Fitzgerald colour coding.")
                    }

                    // US-15 Personal words & hiding + US-16 Custom photos
                    if let vocabulary {
                        Section("Vocabulary & pictures") {
                            if let personalVocabulary, let photos {
                                NavigationLink("Personal words, subfolders & hidden buttons") {
                                    PersonalWordsView(vocabulary: vocabulary,
                                                      personalVocabulary: personalVocabulary,
                                                      photos: photos)
                                }
                                .frame(minHeight: BoardMetrics.minTargetSize)
                                .accessibilityIdentifier("personal-words-link")
                            }

                            if let photos {
                                NavigationLink(AppText.settingsCustomPhotos.string) {
                                    CustomPhotosView(vocabulary: vocabulary,
                                                     photos: photos,
                                                     personalVocabulary: personalVocabulary)
                                }
                                .frame(minHeight: BoardMetrics.minTargetSize)
                                .accessibilityIdentifier("custom-photos-link")
                            }
                        }
                    }

                    // US-17 Offline Backup & Restore via Files
                    if let personalVocabulary, let photos {
                        Section {
                            Button {
                                startExport(personalVocabulary: personalVocabulary, photos: photos)
                            } label: {
                                Label("Export backup to Files", systemImage: "square.and.arrow.up")
                                    .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                            }
                            .accessibilityIdentifier("export-backup-button")

                            Button {
                                showingImporter = true
                            } label: {
                                Label("Import backup from Files", systemImage: "square.and.arrow.down")
                                    .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                            }
                            .accessibilityIdentifier("import-backup-button")

                            if let backupStatusMessage {
                                Text(verbatim: backupStatusMessage)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } header: {
                            Text("Backup & restore")
                        } footer: {
                            Text("Saves a single file with your settings, personal words, subfolders, hidden seats, and custom photos to On My iPad or AirDrop. Works offline. Your edit PIN is never included.")
                        }
                    }

                    // US-13 Re-open guided setup
                    Section {
                        Button("Run guided setup again") {
                            showingGuidedSetup = true
                        }
                        .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                        .accessibilityIdentifier("rerun-setup-button")
                    }

                    // US-14 Edit lock PIN
                    Section {
                        HStack {
                            SecureField(AppText.settingsPinNewPlaceholder.string, text: $newPIN)
                                .keyboardType(.numberPad)
                                .frame(minHeight: BoardMetrics.minTargetSize)
                                .accessibilityIdentifier("new-pin-field")
                            Button(AppText.settingsPinSave.string) {
                                do {
                                    try editLock.setPIN(newPIN)
                                    newPIN = ""
                                    pinStatusMessage = AppText.settingsPinSaved.string
                                } catch {
                                    pinStatusMessage = AppText.settingsPinInvalid.string
                                }
                            }
                            .buttonStyle(.bordered)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                        }
                        if editLock.hasPIN {
                            Button(AppText.settingsPinRemove.string, role: .destructive) {
                                try? editLock.removePIN()
                                pinStatusMessage = AppText.settingsPinRemoved.string
                            }
                            .frame(minHeight: BoardMetrics.minTargetSize)
                        }
                        if let pinStatusMessage {
                            Text(verbatim: pinStatusMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Button(AppText.settingsLockNow.string) {
                            editLock.lock()
                        }
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("lock-editing-button")
                    } header: {
                        AppText.settingsPinHeading.text
                    } footer: {
                        AppText.settingsPinFooter.text
                    }
                } else {
                    Section {
                        Label(AppText.settingsLocked.string, systemImage: "lock.fill")
                            .frame(minHeight: BoardMetrics.minTargetSize)

                        if editLock.hasPIN {
                            SecureField(AppText.settingsPinEnterPlaceholder.string, text: $pinEntry)
                                .keyboardType(.numberPad)
                                .frame(minHeight: BoardMetrics.minTargetSize)
                                .accessibilityIdentifier("unlock-pin-field")
                            Button(AppText.settingsPinUnlock.string) {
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
                                AppText.settingsPinWrong.text
                                    .font(.caption)
                                    .foregroundStyle(.red)
                            }
                        } else {
                            AppText.settingsUnlockHoldPrompt.text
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
                                .accessibilityLabel(AppText.settingsUnlockHoldPrompt.text)
                                .accessibilityIdentifier("unlock-hold-button")
                        }
                    } footer: {
                        (editLock.hasPIN ? AppText.settingsUnlockPinFooter.text : AppText.settingsUnlockHoldFooter.text)
                    }
                }

                Section {
                    NavigationLink(AppText.settingsAbout.string) { AboutView() }
                        .frame(minHeight: BoardMetrics.minTargetSize)
                    if let url = AppConfig.privacyPolicyURL {
                        // Opens Safari only when tapped. The app itself makes no network calls.
                        Link(AppText.settingsPrivacy.string, destination: url)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                    }
                }
            }
            .navigationTitle(AppText.settingsTitle.text)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(AppText.settingsDone.string) {
                        editLock.lock()
                        dismiss()
                    }
                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
            }
            .onDisappear {
                editLock.lock()
            }
            .fileExporter(isPresented: $showingExporter,
                          document: exportDocument,
                          contentType: .json,
                          defaultFilename: "SC-Talk-Backup") { result in
                switch result {
                case .success:
                    backupStatusMessage = "Backup saved."
                case .failure:
                    backupStatusMessage = "Backup export was cancelled or could not be saved."
                }
            }
            .fileImporter(isPresented: $showingImporter,
                          allowedContentTypes: [.json]) { result in
                handleImportSelection(result)
            }
            .alert("Replace current board?",
                   isPresented: Binding(get: { pendingImportBackup != nil },
                                        set: { if !$0 { pendingImportBackup = nil } }),
                   presenting: pendingImportBackup) { backup in
                Button("Cancel", role: .cancel) {
                    pendingImportBackup = nil
                }
                Button("Restore backup", role: .destructive) {
                    if let personalVocabulary, let photos {
                        do {
                            try BackupService.restore(backup,
                                                      to: settings,
                                                      personalVocabulary: personalVocabulary,
                                                      photos: photos)
                            backupStatusMessage = "Backup restored."
                        } catch {
                            backupStatusMessage = "Could not restore backup."
                        }
                    }
                    pendingImportBackup = nil
                }
            } message: { backup in
                Text("This will replace your current settings (\(backup.gridPreset.rawValue) grid), \(backup.personalWords.count) personal word(s), \(backup.hiddenWordIDs.count) hidden button(s), and \(backup.customPhotosBase64.count) custom photo(s). Your edit PIN will not be changed.")
            }
            .fullScreenCover(isPresented: $showingGuidedSetup) {
                SetupView(settings: settings,
                          personalVocabulary: personalVocabulary,
                          editLock: editLock,
                          onPreviewVoice: onPreviewVoice,
                          onFinished: { showingGuidedSetup = false })
            }
        }
    }

    private func startExport(personalVocabulary: PersonalVocabularyStore, photos: CustomPhotoStore) {
        let backup = BackupService.createBackup(settings: settings,
                                                personalVocabulary: personalVocabulary,
                                                photos: photos)
        if let data = try? BackupService.encode(backup) {
            exportDocument = SCTalkBackupDocument(data: data)
            showingExporter = true
        } else {
            backupStatusMessage = "Could not prepare backup."
        }
    }

    private func handleImportSelection(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        guard let data = try? Data(contentsOf: url),
              let backup = try? BackupService.decode(data) else {
            backupStatusMessage = "That file is not a valid SC Talk backup."
            return
        }
        pendingImportBackup = backup
    }
}
