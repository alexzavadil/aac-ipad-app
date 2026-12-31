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
                    AppText.boardLoadError.string,
                    systemImage: "exclamationmark.triangle",
                    description: Text(verbatim: "SC Talk could not open its built-in words. Close the app and open it again.")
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
            VerbTensePopoverView(prompt: prompt, model: model)
                .presentationDetents([.medium])
        }
    }

    private var navigationTitleText: String {
        if let folder = model.activeFolder, let subfolder = model.activeSubfolder {
            return "\(folder.label) › \(subfolder.label)"
        }
        return model.activeFolder?.label ?? AppText.appTitle.string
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
                    .accessibilityLabel(AppText.settingsButton.text)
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
                .background(model.isOnHomeBoard
                        ? ((highContrast || colorScheme == .dark) ? Color(red: 0, green: 0.20, blue: 0.50) : Color.accentColor)
                        : Color(.secondarySystemBackground))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(model.isOnHomeBoard ? ((highContrast || colorScheme == .dark) ? (colorScheme == .dark ? Color.white : Color.black) : Color.accentColor) : (highContrast ? Color.primary : Color.secondary.opacity(0.6)),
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
    @Environment(\.colorScheme) private var colorScheme

    private var highContrast: Bool { model.settings.highContrastEnabled }

    var body: some View {
        HStack(spacing: BoardMetrics.spacing) {
            ScrollView(.horizontal, showsIndicators: false) {
                Group {
                    if model.message.isEmpty {
                        AppText.messageBarPlaceholder.text
                    } else {
                        Text(verbatim: model.messageText)
                    }
                }
                .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                .font(.title2.weight(highContrast ? .bold : .semibold))
                .padding(.horizontal, 12)
                .frame(minHeight: BoardMetrics.minTargetSize)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(colorScheme == .dark
                        ? (highContrast ? Color.black : Color(.secondarySystemBackground))
                        : Color(.secondarySystemBackground))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(highContrast
                        ? (colorScheme == .dark ? Color.white : Color.black)
                        : (colorScheme == .dark ? Color.white.opacity(0.7) : Color.black.opacity(0.5)),
                        lineWidth: highContrast ? 3 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(AppText.messageBarLabel.text)
            .accessibilityValue(model.message.isEmpty
                ? AppText.messageBarEmpty.text
                : Text(verbatim: model.messageText))
            .accessibilityIdentifier("message-bar")

            barButton(
                title: .messageBarSpeak,
                accessibilityLabel: .speakButton,
                systemImage: "speaker.wave.2.fill",
                role: nil,
                prominent: true,
                enabled: model.canSpeak,
                id: "speak-button",
                action: model.speakMessage
            )
            .accessibilityHint(AppText.speakHint.text)

            barButton(
                title: .messageBarDelete,
                accessibilityLabel: .deleteButton,
                systemImage: "delete.left.fill",
                role: nil,
                prominent: false,
                enabled: model.canEdit,
                id: "delete-button",
                action: model.deleteLastWord
            )
            barButton(
                title: .messageBarClear,
                accessibilityLabel: .clearButton,
                systemImage: "trash.fill",
                role: .destructive,
                prominent: false,
                enabled: model.canEdit,
                id: "clear-button",
                action: model.clearMessage
            )
        }
    }

    private func barButton(
        title: AppText,
        accessibilityLabel: AppText,
        systemImage: String,
        role: ButtonRole?,
        prominent: Bool,
        enabled: Bool,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(role: role, action: action) {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                    .font(.title3)
                title.text
                    .font(highContrast ? .caption.weight(.bold) : .caption.weight(.semibold))
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
            .contentShape(Capsule())
        }
        .buttonStyle(MessageBarButtonStyle(enabled: enabled,
                                           prominent: prominent,
                                           destructive: role == .destructive,
                                           highContrast: highContrast,
                                           colorScheme: colorScheme))
        .disabled(!enabled)
        .accessibilityLabel(accessibilityLabel.text)
        .accessibilityIdentifier(id)
    }
}

/// Custom styling prevents the system from fading disabled controls into an unreadable grey.
/// Disabled controls remain fully readable and are distinguished by a dashed outline.
struct MessageBarButtonStyle: ButtonStyle {
    let enabled: Bool
    let prominent: Bool
    let destructive: Bool
    let highContrast: Bool
    let colorScheme: ColorScheme

    private var dark: Bool { colorScheme == .dark }

    private var foreground: Color {
        if enabled && (prominent || destructive) { return .white }
        return dark ? .white : .black
    }

    private var background: Color {
        if enabled && prominent { return Color(red: 0, green: 0.20, blue: 0.50) }
        if enabled && destructive { return Color(red: 0.45, green: 0, blue: 0.04) }
        if dark { return highContrast ? .black : Color(red: 0.13, green: 0.13, blue: 0.15) }
        return .white
    }

    private var border: Color {
        if highContrast || !enabled {
            return dark ? .white : .black
        }
        if prominent || destructive { return dark ? .white : background }
        return dark ? Color.white.opacity(0.8) : Color.black.opacity(0.7)
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .background(background)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(border,
                                  style: StrokeStyle(lineWidth: highContrast ? 3 : 2,
                                                     dash: enabled ? [] : [5, 3]))
            )
            .overlay(
                Capsule()
                    .strokeBorder(foreground, lineWidth: configuration.isPressed ? 4 : 0)
            )
            .contentShape(Capsule())
    }
}
