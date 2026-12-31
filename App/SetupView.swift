import SwiftUI

/// US-13: Full guided first-run setup.
/// Covers: (1) Australian English voice, (2) Grid size, (3) Quick-add People names,
/// (4) Optional 4-digit edit PIN, (5) Short Guided Access tip.
/// Skippable at any time, re-openable from locked Settings, and leaves edit mode locked when done.
struct SetupView: View {
    enum Step: Int, CaseIterable {
        case voice = 0
        case grid
        case people
        case pin
        case guidedAccess
    }

    @ObservedObject var settings: AppSettings
    var personalVocabulary: PersonalVocabularyStore?
    var editLock: EditLock?
    var onPreviewVoice: ((String, String?, Float, Float) -> Void)?
    var onFinished: (() -> Void)?

    @State private var step: Step = .voice
    @State private var selectedVoiceID: String?
    @State private var installedVoices: [VoiceCandidate] = []
    @State private var selectedGrid: GridPreset = .default
    @State private var personName = ""
    @State private var addedPeople: [String] = []
    @State private var optionalPIN = ""
    @State private var pinMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                ProgressView(value: Double(step.rawValue + 1), total: Double(Step.allCases.count))
                    .padding(.horizontal)

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        switch step {
                        case .voice:
                            voiceStep
                        case .grid:
                            gridStep
                        case .people:
                            peopleStep
                        case .pin:
                            pinStep
                        case .guidedAccess:
                            guidedAccessStep
                        }
                    }
                    .padding()
                    .frame(maxWidth: 680, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }

                HStack(spacing: 12) {
                    if step.rawValue > 0 {
                        Button("Back") {
                            step = Step(rawValue: step.rawValue - 1) ?? .voice
                        }
                        .buttonStyle(.bordered)
                        .frame(minWidth: 110, minHeight: BoardMetrics.minTargetSize)
                    }

                    Spacer()

                    if step == .guidedAccess {
                        Button {
                            finishSetup()
                        } label: {
                            AppText.setupStart.text
                                .font(.title3.weight(.bold))
                                .frame(minWidth: 180, minHeight: BoardMetrics.minTargetSize)
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("setup-start")
                    } else {
                        Button {
                            step = Step(rawValue: step.rawValue + 1) ?? .guidedAccess
                        } label: {
                            Text("Next")
                                .font(.title3.weight(.bold))
                                .frame(minWidth: 150, minHeight: BoardMetrics.minTargetSize)
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("setup-next")
                    }
                }
                .padding()
                .frame(maxWidth: 680)
            }
            .navigationTitle(AppText.setupTitle.text)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip") {
                        finishSetup()
                    }
                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                    .accessibilityIdentifier("setup-skip")
                }
            }
            .onAppear {
                selectedGrid = settings.gridPreset
                selectedVoiceID = settings.selectedVoiceIdentifier
                installedVoices = VoiceSelector.sortedEnglishVoices(from: SpeechService.systemVoices())
            }
        }
    }

    private var australianVoices: [VoiceCandidate] {
        installedVoices.filter(\.isAustralianEnglish)
    }

    private var voiceStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("1. Australian English voice")
                .font(.title2.weight(.bold))
            Text("SC Talk speaks on this iPad with no internet required, preferring an Australian English voice (Karen or Lee) by default.")
                .font(.body)
                .foregroundStyle(.secondary)

            Button {
                onPreviewVoice?("Hello, I am ready to talk.",
                                selectedVoiceID,
                                settings.speechRate,
                                settings.speechPitch)
            } label: {
                Label("Test voice", systemImage: "speaker.wave.2.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize)
            }
            .buttonStyle(.bordered)

            setupVoiceChoice(title: "Automatic (Best Australian English)",
                             subtitle: "Uses Karen or Lee (en-AU) when installed",
                             isSelected: selectedVoiceID == nil) {
                selectedVoiceID = nil
            }

            ForEach(australianVoices) { voice in
                setupVoiceChoice(title: voice.name + (voice.qualityLabel.map { " (\($0))" } ?? ""),
                                 subtitle: "Australian English",
                                 isSelected: selectedVoiceID == voice.identifier) {
                    selectedVoiceID = voice.identifier
                }
            }

            Text("Tip: For free Enhanced voices, open iPad Settings → Accessibility → Spoken Content → Voices → English → English (Australia).")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func setupVoiceChoice(title: String, subtitle: String, isSelected: Bool, onTap: @escaping () -> Void) -> some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title).font(.headline)
                    Text(verbatim: subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
            .background(isSelected ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var gridStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("2. Choose starting grid size")
                .font(.title2.weight(.bold))
            AppText.setupExplanation.text
                .font(.body)
                .foregroundStyle(.secondary)

            ForEach(GridPreset.allCases, id: \.self) { preset in
                Button {
                    selectedGrid = preset
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: selectedGrid == preset ? "checkmark.circle.fill" : "circle")
                            .font(.title)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: preset.setupTitle).font(.title3.weight(.semibold))
                            Text(verbatim: preset.setupDetail).font(.body).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                    .background(selectedGrid == preset ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selectedGrid == preset ? .isSelected : [])
                .accessibilityIdentifier("setup-\(preset.rawValue)")
            }
        }
    }

    private var peopleStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("3. Add family & friends (optional)")
                .font(.title2.weight(.bold))
            Text("Add a few important names to the People folder (like siblings, grandparents, a pet, or a teacher). You can always add more later in Settings.")
                .font(.body)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                TextField("Enter a name (e.g. Grandma)", text: $personName)
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: BoardMetrics.minTargetSize)
                Button("Add") {
                    let trimmed = personName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    if let store = personalVocabulary {
                        _ = try? store.addWord(folderID: "people", label: trimmed)
                    }
                    addedPeople.append(trimmed)
                    personName = ""
                }
                .buttonStyle(.borderedProminent)
                .disabled(personName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .frame(minWidth: 80, minHeight: BoardMetrics.minTargetSize)
            }

            if !addedPeople.isEmpty {
                Text("Added to People: \(addedPeople.joined(separator: ", "))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var pinStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("4. Optional 4-digit edit PIN")
                .font(.title2.weight(.bold))
            Text("Settings are locked by default. Without a PIN, adults unlock Settings by pressing and holding for 2 seconds. You can also set an optional 4-digit PIN stored only in this iPad's Keychain.")
                .font(.body)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                SecureField("4-digit PIN (optional)", text: $optionalPIN)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(minHeight: BoardMetrics.minTargetSize)

                Button("Save PIN") {
                    saveOptionalPIN()
                }
                .buttonStyle(.bordered)
                .disabled(optionalPIN.count != 4)
                .frame(minWidth: 110, minHeight: BoardMetrics.minTargetSize)
            }

            if let pinMessage {
                Text(verbatim: pinMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var guidedAccessStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("5. Keep SC Talk open with Guided Access")
                .font(.title2.weight(.bold))
            Text("Apple's built-in Guided Access stops accidental switching out of SC Talk while your child is communicating.")
                .font(.body)
            VStack(alignment: .leading, spacing: 8) {
                Text("1. Open iPad Settings → Accessibility → Guided Access and turn it on.")
                Text("2. Open SC Talk and triple-click the Home or Top button to start.")
                Text("3. Triple-click again and enter your passcode to end Guided Access.")
            }
            .font(.body)
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))

            Text("When you tap Start communicating, edit mode will be locked and SC Talk will be ready to use offline.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func saveOptionalPIN() {
        guard let editLock else { return }
        let wasUnlocked = editLock.isUnlocked
        if !wasUnlocked && !editLock.hasPIN {
            _ = editLock.unlockByHold()
        }
        do {
            try editLock.setPIN(optionalPIN)
            optionalPIN = ""
            pinMessage = "PIN saved on this iPad."
        } catch {
            pinMessage = "Please enter 4 digits (0–9)."
        }
        if !wasUnlocked {
            editLock.lock()
        }
    }

    private func finishSetup() {
        settings.selectedVoiceIdentifier = selectedVoiceID
        settings.completeSetup(with: selectedGrid)
        editLock?.lock()
        onFinished?()
    }
}

extension GridPreset {
    /// "4 × 4", localised as a plain string key per size.
    var setupTitle: String {
        switch self {
        case .grid4x4: return AppText.setupOption4x4.string
        case .grid6x6: return AppText.setupOption6x6.string
        case .grid8x8: return AppText.setupOption8x8.string
        }
    }

    var setupDetail: String {
        switch self {
        case .grid4x4: return AppText.setupDetail4x4.string
        case .grid6x6: return AppText.setupDetail6x6.string
        case .grid8x8: return AppText.setupDetail8x8.string
        }
    }

    /// Short name for pickers.
    var pickerTitle: String {
        switch self {
        case .grid4x4: return AppText.settingsGrid4x4.string
        case .grid6x6: return AppText.settingsGrid6x6.string
        case .grid8x8: return AppText.settingsGrid8x8.string
        }
    }
}
