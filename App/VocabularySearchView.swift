import SwiftUI
import UIKit

/// US-21 + Search upgrades: Offline vocabulary search across core words and all fringe/personal words.
/// - Tapping an existing result speaks it (if speak-on-select is on) and adds it to the message bar.
/// - When the typed word has no exact visible match, offers two >= 60 pt actions at the top:
///   (1) Add "[word]" to message (always available, even when edit mode is locked), and
///   (2) Save "[word]" as a button… (respects the edit lock, unlocking first if needed, then opening the prefilled form).
struct VocabularySearchView: View {
    @ObservedObject var model: BoardViewModel
    @ObservedObject var editLock: EditLock
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @State private var query = ""
    @State private var showingUnlockSheet = false
    @State private var showingAddWordSheet = false
    @State private var pendingWordToSave = ""

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var results: [VocabularySearchResult] {
        model.searchWords(matching: query)
    }

    private var showUnmatchedActions: Bool {
        !trimmedQuery.isEmpty && !model.hasExactVisibleMatch(for: trimmedQuery)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search or type any word…", text: $query)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.title3)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("vocabulary-search-field")
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                                .frame(width: BoardMetrics.minTargetSize, height: BoardMetrics.minTargetSize)
                        }
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(.horizontal, 12)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)

                if results.isEmpty && !showUnmatchedActions {
                    ContentUnavailableView("No matching words",
                                           systemImage: "magnifyingglass",
                                           description: Text("Try a different spelling. Hidden words are excluded from search."))
                } else {
                    List {
                        if showUnmatchedActions {
                            Section {
                                Button {
                                    model.speakAndAddCustomWord(trimmedQuery)
                                    dismiss()
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: "plus.bubble.fill")
                                            .font(.title2)
                                            .foregroundStyle(Color.accentColor)
                                            .frame(width: 44, height: 44)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Add \"\(trimmedQuery)\" to message")
                                                .font(.title3.weight(.semibold))
                                                .foregroundStyle(.primary)
                                            Text("Speaks and adds to the message bar right away")
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                    .frame(minHeight: BoardMetrics.minTargetSize)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Add \(trimmedQuery) to message")
                                .accessibilityIdentifier("search-add-custom-word")

                                if model.data != nil {
                                    Button {
                                        pendingWordToSave = trimmedQuery
                                        if editLock.isUnlocked {
                                            showingAddWordSheet = true
                                        } else {
                                            showingUnlockSheet = true
                                        }
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: editLock.isUnlocked ? "square.and.arrow.down.on.square" : "lock.fill")
                                                .font(.title2)
                                                .foregroundStyle(Color.accentColor)
                                                .frame(width: 44, height: 44)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("Save \"\(trimmedQuery)\" as a button…")
                                                    .font(.title3.weight(.semibold))
                                                    .foregroundStyle(.primary)
                                                Text(editLock.isUnlocked
                                                     ? "Choose a folder and picture to keep this word"
                                                     : "Adult unlock required to save a new button")
                                                    .font(.subheadline)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                        }
                                        .frame(minHeight: BoardMetrics.minTargetSize)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Save \(trimmedQuery) as a button")
                                    .accessibilityIdentifier("search-save-custom-word")
                                }
                            } header: {
                                Text("Word not on board yet")
                            }
                        }

                        if !results.isEmpty {
                            Section(showUnmatchedActions ? "Similar existing words" : "Words") {
                                ForEach(results) { hit in
                                    Button {
                                        model.select(hit)
                                        dismiss()
                                    } label: {
                                        HStack(spacing: 12) {
                                            let hitStyle = BoardTheme.tileStyle(baseFill: model.fillColour(forKey: hit.colourKey),
                                                                                baseText: model.textColour,
                                                                                colorScheme: colorScheme,
                                                                                highContrast: model.settings.highContrastEnabled,
                                                                                isNegation: hit.isNegation,
                                                                                showsTextOnly: hit.source == .text && model.customPhoto(for: hit.id) == nil)
                                            resultIcon(hit, style: hitStyle)
                                                .frame(width: 52, height: 52)
                                                .background(hitStyle.background)
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                                .overlay(RoundedRectangle(cornerRadius: 10)
                                                    .stroke(hitStyle.border, lineWidth: hitStyle.borderWidth))

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(verbatim: hit.label)
                                                    .font(.title3.weight(.semibold))
                                                    .foregroundStyle(.primary)
                                                Text(verbatim: hit.locationLabel)
                                                    .font(.subheadline)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                        }
                                        .frame(minHeight: BoardMetrics.minTargetSize)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("\(hit.label), in \(hit.locationLabel)")
                                    .accessibilityHint("Double-tap to add this word to the message")
                                    .accessibilityIdentifier("search-result-\(hit.id)")
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Search words")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
            }
            .sheet(isPresented: $showingUnlockSheet) {
                SearchEditUnlockSheet(editLock: editLock) {
                    showingUnlockSheet = false
                    showingAddWordSheet = true
                }
            }
            .sheet(isPresented: $showingAddWordSheet) {
                if let vocabulary = model.data {
                    AddPersonalWordSheet(vocabulary: vocabulary,
                                         personalVocabulary: model.personalVocabulary,
                                         photos: model.photos,
                                         initialLabel: pendingWordToSave)
                }
            }
            .onDisappear {
                editLock.lock()
            }
        }
    }

    @ViewBuilder
    private func resultIcon(_ hit: VocabularySearchResult, style: TileStyle) -> some View {
        if let custom = model.customPhoto(for: hit.id) {
            Image(uiImage: custom).resizable().scaledToFill()
        } else if let symbol = hit.symbol, UIImage(named: symbol) != nil {
            if style.usesLightSymbolPlate {
                Image(symbol)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .padding(4)
            } else {
                Image(symbol).resizable().scaledToFit().padding(4)
            }
        } else {
            Text(verbatim: String(hit.label.prefix(3)))
                .font(.headline.weight(.bold))
                .foregroundStyle(style.text)
        }
    }
}

/// Guides an adult through unlocking EditLock (2-second hold or 4-digit PIN) before saving a word from Search.
private struct SearchEditUnlockSheet: View {
    @ObservedObject var editLock: EditLock
    let onUnlocked: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var pinEntry = ""
    @State private var pinError = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label(AppText.settingsLocked.string, systemImage: "lock.fill")
                        .frame(minHeight: BoardMetrics.minTargetSize)

                    if editLock.hasPIN {
                        SecureField(AppText.settingsPinEnterPlaceholder.string, text: $pinEntry)
                            .keyboardType(.numberPad)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                        Button(AppText.settingsPinUnlock.string) {
                            if editLock.unlock(pin: pinEntry) {
                                pinEntry = ""
                                pinError = false
                                onUnlocked()
                            } else {
                                pinError = true
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .frame(minHeight: BoardMetrics.minTargetSize)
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
                                if editLock.unlockByHold() {
                                    onUnlocked()
                                }
                            }
                            .accessibilityAddTraits(.isButton)
                            .accessibilityLabel(AppText.settingsUnlockHoldPrompt.text)
                            .accessibilityAction {
                                if editLock.unlockByHold() {
                                    onUnlocked()
                                }
                            }
                    }
                } footer: {
                    Text("Unlock editing to save a new button to a folder. Edit mode locks again when Search closes.")
                }
            }
            .navigationTitle("Unlock to save button")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
