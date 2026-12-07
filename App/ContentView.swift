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
                    VStack(spacing: BoardMetrics.spacing) {
                        MessageBarView(text: model.messageText)
                        BoardGridView(model: model)
                        BottomBarView(canSpeak: model.canSpeak,
                                      onSpeak: { model.speakMessage() },
                                      onSettings: { showingSettings = true })
                    }
                    .padding(.horizontal, BoardMetrics.spacing)
                    .padding(.bottom, BoardMetrics.spacing)
                }
            }
            .navigationTitle(Text("app.title"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(settings: model.settings)
        }
    }
}

/// Shows the message being built. Read as one element by VoiceOver.
struct MessageBarView: View {
    let text: String

    var body: some View {
        Group {
            if text.isEmpty {
                Text("message.placeholder").foregroundStyle(.secondary)
            } else {
                Text(verbatim: text)
            }
        }
        .font(.title.weight(.semibold))
        .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityIdentifier("message-bar")
    }

    private var accessibilityText: Text {
        text.isEmpty ? Text("message.accessibility.empty") : Text("message.accessibility \(text)")
    }
}

/// Settings and Speak, below the grid so they come after it in Switch Control order.
struct BottomBarView: View {
    let canSpeak: Bool
    let onSpeak: () -> Void
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: BoardMetrics.spacing) {
            Button(action: onSettings) {
                Image(systemName: "gearshape")
                    .font(.title2)
                    .frame(width: BoardMetrics.minTargetSize, height: BoardMetrics.minTargetSize)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(Text("settings.button"))
            .accessibilityIdentifier("settings-button")

            Button(action: onSpeak) {
                Label("speak.button", systemImage: "speaker.wave.2.fill")
                    .font(.title2.weight(.bold))
                    .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canSpeak)
            .accessibilityHint(Text("speak.hint"))
            .accessibilityIdentifier("speak-button")
        }
    }
}

#Preview {
    ContentView()
}
