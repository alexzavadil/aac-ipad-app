import SwiftUI

/// Optional verb-tense chooser shown when `verbTensesEnabled` is on and a green verb button is tapped.
/// Large >= 60 pt targets styled with the green Fitzgerald verb colour, VoiceOver & Switch Control accessible.
struct VerbTensePopoverView: View {
    let prompt: VerbTensePrompt
    @ObservedObject var model: BoardViewModel

    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Choose a word form")
                    .font(.title3)
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(prompt.forms, id: \.self) { form in
                        Button {
                            model.selectVerbForm(form)
                        } label: {
                            Text(verbatim: form)
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(model.textColour)
                                .frame(maxWidth: .infinity, minHeight: 84)
                                .padding(.horizontal, 12)
                                .background(model.fillColour(forKey: "green"))
                                .overlay(RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.black.opacity(0.45), lineWidth: 2.5))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(form)
                        .accessibilityHint("Double-tap to speak and add \(form) to the message")
                        .accessibilityIdentifier("verb-form-\(form)")
                    }
                }
                .padding(.horizontal)

                Spacer(minLength: 0)
            }
            .padding(.top, 16)
            .navigationTitle(Text(verbatim: prompt.baseLabel))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        model.dismissVerbPrompt()
                    }
                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                    .accessibilityIdentifier("verb-tense-cancel")
                }
            }
        }
        .presentationDetents([.medium])
    }
}
