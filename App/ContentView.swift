import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var model = BoardViewModel()
    @StateObject private var editLock = EditLock()
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if model.loadFailed {
                    Text("board.loadError")
                        .font(.title3)
                        .padding()
                } else {
                    boardScreen
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(settings: model.settings, editLock: editLock, photos: model.photos, vocabulary: model.data)
        }
        // First run only: choose the grid size. Cannot be swiped away, so setup is always completed once.
        .fullScreenCover(isPresented: Binding(
            get: { !model.settings.hasCompletedSetup && !model.loadFailed },
            set: { _ in })) {
            SetupView(settings: model.settings)
        }
    }

    private var navigationTitle: Text {
        if let folder = model.activeFolder {
            return Text(verbatim: folder.label)
        }
        return Text("app.title")
    }

    /// Visual order: message bar and controls at top, with Settings at the top right, then the fixed Home + folder
    /// toolbar below it (never taking a core seat), then the grid (core home board or active fringe page).
    /// There is no bottom bar, so the full 8x8 grid has the rest of the screen.
    /// Accessibility order (VoiceOver and Switch Control): grid first (3), message controls (2),
    /// Home + folder bar (1.5). Settings sits last in the top row.
    private var boardScreen: some View {
        VStack(spacing: BoardMetrics.spacing) {
            MessageControlsView(text: model.messageText,
                                canSpeak: model.canSpeak,
                                canEdit: model.canEdit,
                                onSpeak: { model.speakMessage() },
                                onDelete: { model.deleteLastWord() },
                                onClear: { model.clearMessage() },
                                onSettings: { showingSettings = true })
                .accessibilityElement(children: .contain)
                .accessibilitySortPriority(2)

            FolderNavigationBar(model: model)
                .accessibilityElement(children: .contain)
                .accessibilitySortPriority(1.5)

            Group {
                if let folder = model.activeFolder {
                    FringeGridView(folder: folder, model: model)
                } else {
                    BoardGridView(model: model)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilitySortPriority(3)

        }
        .padding(.horizontal, BoardMetrics.spacing)
        .padding(.bottom, BoardMetrics.spacing)
    }
}

/// US-07: Fixed Home button (at least 60 pt, always in the same leading spot on every fringe page)
/// alongside the fringe folder toolbar, which never occupies a core-word seat.
struct FolderNavigationBar: View {
    @ObservedObject var model: BoardViewModel

    var body: some View {
        HStack(spacing: BoardMetrics.spacing) {
            Button { model.returnHome() } label: {
                VStack(spacing: 2) {
                    Image(systemName: "house.fill")
                        .font(.title3)
                        .accessibilityHidden(true)
                    Text("nav.home")
                        .font(.caption.weight(.bold))
                        .lineLimit(1)
                }
                // Same colours on the home board and on every fringe page. Previously the icon and label
                // switched to the near-black cell text colour (#1A1A1A) on fringe pages, which read as
                // the Home button "going black". The current page is shown by the thicker border instead.
                .foregroundStyle(Color.white)
                .frame(minWidth: 76, minHeight: BoardMetrics.minTargetSize)
                .padding(.horizontal, 6)
                .background(Color.accentColor)
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.black.opacity(model.isOnHomeBoard ? 0.9 : 0.45),
                            lineWidth: model.isOnHomeBoard ? 4 : 2))
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("nav.home"))
            .accessibilityHint(Text("nav.home.hint"))
            .accessibilityAddTraits(model.isOnHomeBoard ? .isSelected : [])
            .accessibilityIdentifier("home-button")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: BoardMetrics.spacing) {
                    ForEach(model.folders) { folder in
                        let isSelected = model.activeFolderID == folder.id
                        Button { model.openFolder(folder) } label: {
                            VStack(spacing: 2) {
                                if let symbol = folder.symbol, UIImage(named: symbol) != nil {
                                    Image(symbol)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(height: 30)
                                        .accessibilityHidden(true)
                                }
                                Text(verbatim: folder.label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(model.textColour)
                                    .lineLimit(1)
                            }
                            .frame(minWidth: 84, minHeight: BoardMetrics.minTargetSize)
                            .padding(.horizontal, 8)
                            .background(model.fillColour(for: folder))
                            .overlay(RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.black.opacity(isSelected ? 0.9 : 0.4),
                                        lineWidth: isSelected ? 4 : 2))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(folder.label)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("folder-\(folder.id)")
                    }
                }
            }
        }
        .frame(minHeight: BoardMetrics.minTargetSize)
    }
}

/// The message bar plus Speak, Delete (last word) and Clear, in one row at the top.
/// Tapping the message bar also speaks the message.
struct MessageControlsView: View {
    let text: String
    let canSpeak: Bool
    let canEdit: Bool
    let onSpeak: () -> Void
    let onDelete: () -> Void
    let onClear: () -> Void
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: BoardMetrics.spacing) {
            messageBar

            Button(action: onSpeak) {
                Label("speak.button", systemImage: "speaker.wave.2.fill")
                    .font(.title3.weight(.bold))
                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canSpeak)
            .accessibilityHint(Text("speak.hint"))
            .accessibilityIdentifier("speak-button")

            Button(action: onDelete) {
                Image(systemName: "delete.left")
                    .font(.title2)
                    .frame(width: BoardMetrics.minTargetSize, height: BoardMetrics.minTargetSize)
            }
            .buttonStyle(.bordered)
            .disabled(!canEdit)
            .accessibilityLabel(Text("delete.button"))
            .accessibilityIdentifier("delete-button")

            Button(action: onClear) {
                Image(systemName: "trash")
                    .font(.title2)
                    .frame(width: BoardMetrics.minTargetSize, height: BoardMetrics.minTargetSize)
            }
            .buttonStyle(.bordered)
            .disabled(!canEdit)
            .accessibilityLabel(Text("clear.button"))
            .accessibilityIdentifier("clear-button")

            // Settings, top right. Opens the locked settings sheet (edit lock unchanged).
            Button(action: onSettings) {
                Image(systemName: "gearshape")
                    .font(.title2)
                    .frame(width: BoardMetrics.minTargetSize, height: BoardMetrics.minTargetSize)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(Text("settings.button"))
            .accessibilityIdentifier("settings-button")
        }
    }

    /// The message itself. It is a button so tapping it speaks the message.
    private var messageBar: some View {
        Button(action: onSpeak) {
            Group {
                if text.isEmpty {
                    Text("message.placeholder").foregroundStyle(.secondary)
                } else {
                    Text(verbatim: text)
                }
            }
            .font(.title.weight(.semibold))
            .foregroundStyle(Color.primary)
            .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!canSpeak)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint(Text("message.hint"))
        .accessibilityIdentifier("message-bar")
    }

    private var accessibilityText: Text {
        text.isEmpty ? Text("message.accessibility.empty") : Text("message.accessibility \(text)")
    }
}

#Preview {
    ContentView()
}
