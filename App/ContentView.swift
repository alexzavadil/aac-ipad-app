import SwiftUI

struct ContentView: View {
    @StateObject private var model = BoardViewModel()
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
            .navigationTitle(Text("app.title"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(settings: model.settings)
        }
        // First run only: choose the grid size. Cannot be swiped away, so setup is always completed once.
        .fullScreenCover(isPresented: Binding(
            get: { !model.settings.hasCompletedSetup && !model.loadFailed },
            set: { _ in })) {
            SetupView(settings: model.settings)
        }
    }

    /// Visual order: message bar and its controls at the top, then the grid, then settings.
    /// Accessibility order (VoiceOver and Switch Control): the grid first, then the message
    /// controls, then settings. Higher sort priority is reached first.
    private var boardScreen: some View {
        VStack(spacing: BoardMetrics.spacing) {
            MessageControlsView(text: model.messageText,
                                canSpeak: model.canSpeak,
                                canEdit: model.canEdit,
                                onSpeak: { model.speakMessage() },
                                onDelete: { model.deleteLastWord() },
                                onClear: { model.clearMessage() })
                .accessibilityElement(children: .contain)
                .accessibilitySortPriority(2)

            BoardGridView(model: model)
                .accessibilityElement(children: .contain)
                .accessibilitySortPriority(3)

            HStack {
                Spacer()
                Button { showingSettings = true } label: {
                    Image(systemName: "gearshape")
                        .font(.title2)
                        .frame(width: BoardMetrics.minTargetSize, height: BoardMetrics.minTargetSize)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel(Text("settings.button"))
                .accessibilityIdentifier("settings-button")
            }
            .accessibilityElement(children: .contain)
            .accessibilitySortPriority(1)
        }
        .padding(.horizontal, BoardMetrics.spacing)
        .padding(.bottom, BoardMetrics.spacing)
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
