import SwiftUI

/// 100% offline typing keyboard view for spelling novel words or full sentences anytime,
/// even when edit mode is locked. Includes a large-text draft field, offline Australian English
/// word prediction chips (>=60 pt), and large Speak / Add to message / Clear controls.
struct KeyboardView: View {
    @ObservedObject var model: BoardViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isDraftFocused: Bool

    @State private var draft = ""

    private var predictor: WordPredictor {
        model.makeWordPredictor()
    }

    private var suggestions: [String] {
        predictor.suggestions(for: draft, limit: 6)
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                // Large-text input bar
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Type a word or sentence…", text: $draft, axis: .vertical)
                        .font(.title2.weight(.semibold))
                        .lineLimit(2...4)
                        .textFieldStyle(.plain)
                        .padding(14)
                        .frame(minHeight: 84, alignment: .topLeading)
                        .background(Color(.secondarySystemBackground))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(model.settings.highContrastEnabled ? Color.primary : Color.secondary.opacity(0.45),
                                        lineWidth: model.settings.highContrastEnabled ? 3 : 2)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .focused($isDraftFocused)
                        .autocorrectionDisabled(false)
                        .accessibilityLabel("Typed message")
                        .accessibilityIdentifier("keyboard-draft-field")

                    // Offline word prediction strip (>=60 pt chips)
                    if !suggestions.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(suggestions, id: \.self) { word in
                                    Button {
                                        draft = WordPredictor.applyingSuggestion(word, to: draft)
                                        isDraftFocused = true
                                    } label: {
                                        Text(verbatim: word)
                                            .font(.title3.weight(.semibold))
                                            .padding(.horizontal, 18)
                                            .frame(minWidth: BoardMetrics.minTargetSize,
                                                   minHeight: BoardMetrics.minTargetSize)
                                            .background(Color.accentColor.opacity(0.16))
                                            .foregroundStyle(Color.primary)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(model.settings.highContrastEnabled ? Color.primary : Color.accentColor,
                                                            lineWidth: model.settings.highContrastEnabled ? 3 : 2)
                                            )
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Insert word \(word)")
                                    .accessibilityIdentifier("prediction-\(word)")
                                }
                            }
                            .padding(.vertical, 2)
                        }
                        .accessibilityElement(children: .contain)
                        .accessibilityLabel("Word suggestions")
                    }
                }

                // Primary action bar: Speak, Add to message, Clear (>=60 pt targets)
                HStack(spacing: 12) {
                    Button {
                        model.speakDraftText(trimmedDraft)
                    } label: {
                        Label("Speak", systemImage: "speaker.wave.2.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(trimmedDraft.isEmpty)
                    .accessibilityIdentifier("keyboard-speak-button")

                    Button {
                        model.speakAndAddCustomWord(trimmedDraft)
                        dismiss()
                    } label: {
                        Label("Add to message", systemImage: "plus.bubble.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .disabled(trimmedDraft.isEmpty)
                    .accessibilityIdentifier("keyboard-add-button")

                    Button(role: .destructive) {
                        draft = ""
                        isDraftFocused = true
                    } label: {
                        Label("Clear", systemImage: "trash")
                            .font(.headline)
                            .frame(minWidth: 104, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .disabled(draft.isEmpty)
                    .accessibilityIdentifier("keyboard-clear-button")
                }

                Spacer()
            }
            .padding(16)
            .navigationTitle("Keyboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("keyboard-done-button")
                }
            }
            .onAppear {
                isDraftFocused = true
            }
        }
    }
}
