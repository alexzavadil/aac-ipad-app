import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var model = BoardViewModel()
    @StateObject private var editLock = EditLock()
    @State private var showingSettings = false
    @State private var showingSearch = false
    @State private var showingKeyboard = false

    var body: some View {
        Group {
            if model.loadFailed {
                ContentUnavailableView(
                    String(localized: "error.vocabulary.title"),
                    systemImage: "exclamationmark.triangle",
                    description: Text("error.vocabulary.body")
                )
            } else if !model.settings.hasCompletedSetup {
                SetupView(settings: model.settings,
                          personalVocabulary: model.personalVocabulary,
                          editLock: editLock,
                          onPreviewVoice: { sample, voiceID, rate, pitch in
                              model.previewVoice(sample, voiceIdentifier: voiceID, rate: rate, pitch: pitch)
                          })
            } else {
                boardScreen
            }
        }
        .preferredColorScheme(model.settings.appearanceMode.preferredColorScheme)
        .sheet(isPresented: $showingSettings) {
            SettingsView(settings: model.settings,
                         editLock: editLock,
                         photos: model.photos,
                         personalVocabulary: model.personalVocabulary,
                         vocabulary: model.data,
                         onPreviewVoice: { sample, voiceID, rate, pitch in
                             model.previewVoice(sample, voiceIdentifier: voiceID, rate: rate, pitch: pitch)
                         })
        }
        .sheet(isPresented: $showingSearch) {
            VocabularySearchView(model: model, editLock: editLock)
        }
        .sheet(isPresented: $showingKeyboard) {
            KeyboardView(model: model)
        }
        .sheet(item: $model.activeVerbPrompt) { prompt in
            VerbTensePopoverView(
                prompt: prompt,
                onSelect: { form in model.selectVerbForm(form) },
                onCancel: { model.dismissVerbPrompt() }
            )
            .presentationDetents([.medium])
        }
    }

    private var navigationTitleText: String {
        if let folder = model.activeFolder, let subfolder = model.activeSubfolder {
            return "\(folder.label) › \(subfolder.label)"
        }
        return model.activeFolder?.label ?? String(localized: "app.title")
    }

    private var boardScreen: some View {
        NavigationStack {
            VStack(spacing: BoardMetrics.spacing) {
                MessageBarView(model: model)
                FolderNavigationBar(model: model,
                                    onSearch: { showingSearch = true },
                                    onKeyboard: { showingKeyboard = true })
                if let folder = model.activeFolder, let subfolder = model.activeSubfolder {
                    SubfolderGridView(model: model, folder: folder, subfolder: subfolder)
                } else if let folder = model.activeFolder {
                    FringeGridView(model: model, folder: folder)
                } else {
                    BoardGridView(model: model)
                }
            }
            .padding(BoardMetrics.spacing)
            .navigationTitle(navigationTitleText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape")
                            .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                    }
                    .accessibilityLabel(Text("settings.open"))
                    .accessibilityIdentifier("settings-button")
                }
            }
        }
    }
}

/// US-07, US-21 & US-23: Fixed Home, Back (when in subfolder), Search, Keyboard, and fringe folder strip.
/// Keeps the exact single-row height (>=60 pt) so all 8 rows of the grid fit without scrolling on iPad.
struct FolderNavigationBar: View {
    @ObservedObject var model: BoardViewModel
    let onSearch: () -> Void
    let onKeyboard: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var highContrast: Bool { model.settings.highContrastEnabled }

    var body: some View {
        HStack(spacing: BoardMetrics.spacing) {
            if model.activeSubfolder != nil {
                Button { model.navigateUp() } label: {
                    VStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.title3.weight(.bold))
                        Text("Back")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(Color.primary)
                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                    .padding(.horizontal, 6)
                    .background(Color(.secondarySystemBackground))
                    .overlay(RoundedRectangle(cornerRadius: 10)
                        .stroke(highContrast ? Color.primary : Color.secondary.opacity(0.6),
                                lineWidth: highContrast ? 3 : 2))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back to \(model.activeFolder?.label ?? "folder")")
                .accessibilityIdentifier("subfolder-back-button")
            }

            // Fixed Home button (US-07): always returns straight to the core home board.
            Button { model.returnHome() } label: {
                VStack(spacing: 2) {
                    Image(systemName: "house.fill")
                        .font(.title3)
                    Text("Home")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(model.isOnHomeBoard ? Color.white : Color.primary)
                .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                .padding(.horizontal, 6)
                .background(model.isOnHomeBoard ? Color.accentColor : Color(.secondarySystemBackground))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(model.isOnHomeBoard ? Color.accentColor : (highContrast ? Color.primary : Color.secondary.opacity(0.6)),
                            lineWidth: model.isOnHomeBoard || highContrast ? 3 : 2))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Home")
            .accessibilityHint("Return to the core home board")
            .accessibilityIdentifier("home-button")

            // Offline Search button (US-21)
            Button(action: onSearch) {
                VStack(spacing: 2) {
                    Image(systemName: "magnifyingglass")
                        .font(.title3)
                    Text("Search")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(Color.primary)
                .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                .padding(.horizontal, 6)
                .background(Color(.secondarySystemBackground))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(highContrast ? Color.primary : Color.secondary.opacity(0.6),
                            lineWidth: highContrast ? 3 : 2))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search words")
            .accessibilityHint("Find any word across the core board and all folders")
            .accessibilityIdentifier("search-button")

            // Offline Typing Keyboard button
            Button(action: onKeyboard) {
                VStack(spacing: 2) {
                    Image(systemName: "keyboard")
                        .font(.title3)
                    Text("Keyboard")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(Color.primary)
                .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                .padding(.horizontal, 6)
                .background(Color(.secondarySystemBackground))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(highContrast ? Color.primary : Color.secondary.opacity(0.6),
                            lineWidth: highContrast ? 3 : 2))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Keyboard")
            .accessibilityHint("Type any word or sentence offline with word suggestions")
            .accessibilityIdentifier("keyboard-button")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: BoardMetrics.spacing) {
                    ForEach(model.folders) { folder in
                        let isSelected = model.activeFolderID == folder.id
                        let style = BoardTheme.tileStyle(baseFill: model.fillColour(for: folder),
                                                         baseText: model.textColour,
                                                         colorScheme: colorScheme,
                                                         highContrast: highContrast,
                                                         isNegation: false,
                                                         showsTextOnly: false)
                        Button { model.openFolder(folder) } label: {
                            VStack(spacing: 2) {
                                if let symbol = folder.symbol, UIImage(named: symbol) != nil {
                                    if style.usesLightSymbolPlate {
                                        Image(symbol)
                                            .resizable()
                                            .scaledToFit()
                                            .padding(2)
                                            .background(Color.white)
                                            .clipShape(RoundedRectangle(cornerRadius: 5))
                                            .frame(height: 30)
                                            .accessibilityHidden(true)
                                    } else {
                                        Image(symbol)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(height: 30)
                                            .accessibilityHidden(true)
                                    }
                                }
                                Text(verbatim: folder.label)
                                    .font(.caption.weight(highContrast ? .bold : .semibold))
                                    .foregroundStyle(style.text)
                                    .lineLimit(1)
                            }
                            .frame(minWidth: 78, minHeight: BoardMetrics.minTargetSize)
                            .padding(.horizontal, 8)
                            .background(style.background)
                            .overlay(RoundedRectangle(cornerRadius: 10)
                                .stroke(isSelected ? Color.accentColor : style.border,
                                        lineWidth: isSelected ? 4 : style.borderWidth))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(folder.label) folder")
                        .accessibilityHint("Opens the \(folder.label) words")
                        .accessibilityIdentifier("folder-\(folder.id)")
                    }
                }
            }
        }
    }
}

struct MessageBarView: View {
    @ObservedObject var model: BoardViewModel

    private var highContrast: Bool { model.settings.highContrastEnabled }

    var body: some View {
        HStack(spacing: BoardMetrics.spacing) {
            ScrollView(.horizontal, showsIndicators: false) {
                Group {
                    if model.message.isEmpty {
                        Text("messageBar.placeholder")
                            .foregroundStyle(.secondary)
                    } else {
                        Text(verbatim: model.messageText)
                            .foregroundStyle(.primary)
                    }
                }
                .font(.title2.weight(highContrast ? .bold : .semibold))
                .padding(.horizontal, 12)
                .frame(minHeight: BoardMetrics.minTargetSize)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(highContrast ? Color.primary : Color.secondary.opacity(0.35),
                        lineWidth: highContrast ? 3 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("messageBar.label"))
            .accessibilityValue(model.message.isEmpty
                ? Text("messageBar.empty")
                : Text(verbatim: model.messageText))
            .accessibilityIdentifier("message-bar")

            barButton(
                title: "messageBar.speak",
                systemImage: "speaker.wave.2.fill",
                role: nil,
                prominent: true,
                enabled: model.canSpeak,
                id: "speak-button",
                action: model.speakMessage
            )
            barButton(
                title: "messageBar.delete",
                systemImage: "delete.left.fill",
                role: nil,
                prominent: false,
                enabled: model.canEdit,
                id: "delete-button",
                action: model.deleteLastWord
            )
            barButton(
                title: "messageBar.clear",
                systemImage: "trash.fill",
                role: .destructive,
                prominent: false,
                enabled: model.canEdit,
                id: "clear-button",
                action: model.clearMessage
            )
        }
    }

    @ViewBuilder
    private func barButton(
        title: LocalizedStringKey,
        systemImage: String,
        role: ButtonRole?,
        prominent: Bool,
        enabled: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        let button = Button(role: role, action: action) {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                    .font(.title3)
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
            .padding(.horizontal, 6)
            .contentShape(Rectangle())
        }
        .disabled(!enabled)
        .accessibilityIdentifier(id)

        if prominent {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }
}
