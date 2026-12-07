import SwiftUI

/// Drives the board: loads the vocabulary and speaks when a button is tapped.
@MainActor
final class BoardViewModel: ObservableObject {
    @Published private(set) var vocabulary: Vocabulary
    @Published private(set) var loadFailed = false
    private let speaker: Speaking

    init(vocabulary: Vocabulary? = nil,
         speaker: Speaking = SpeechService(),
         bundle: Bundle = Bundle(for: SpeechService.self)) {
        self.speaker = speaker
        if let vocabulary {
            self.vocabulary = vocabulary
        } else if let loaded = try? Vocabulary.loadBundled(from: bundle) {
            self.vocabulary = loaded
        } else {
            self.vocabulary = .empty
            self.loadFailed = true
        }
    }

    func tap(_ item: VocabularyItem) {
        speaker.speak(item.word)
    }
}

enum BoardMetrics {
    /// Minimum touch target in points (Apple recommends at least 44; AAC users need larger).
    static let minTargetSize: CGFloat = 60
    static let spacing: CGFloat = 8
}

struct ContentView: View {
    @StateObject private var model = BoardViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if model.loadFailed {
                    Text("board.loadError")
                        .font(.title3)
                        .padding()
                } else {
                    BoardGridView(vocabulary: model.vocabulary, onTap: model.tap)
                }
            }
            .navigationTitle(Text("app.title"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// A fixed-position rows x columns grid. Each cell is at least `minTargetSize` square;
/// if the screen is too small the grid scrolls instead of shrinking the buttons.
struct BoardGridView: View {
    let vocabulary: Vocabulary
    let onTap: (VocabularyItem) -> Void

    var body: some View {
        GeometryReader { proxy in
            let spacing = BoardMetrics.spacing
            let columns = CGFloat(vocabulary.columns)
            let rows = CGFloat(vocabulary.rows)
            let availableWidth = proxy.size.width - spacing * (columns + 1)
            let availableHeight = proxy.size.height - spacing * (rows + 1)
            let cellWidth = max(BoardMetrics.minTargetSize, availableWidth / columns)
            let cellHeight = max(BoardMetrics.minTargetSize, availableHeight / rows)

            ScrollView([.vertical, .horizontal]) {
                VStack(spacing: spacing) {
                    ForEach(0..<vocabulary.rows, id: \.self) { row in
                        HStack(spacing: spacing) {
                            ForEach(0..<vocabulary.columns, id: \.self) { col in
                                cell(row: row, col: col)
                                    .frame(width: cellWidth, height: cellHeight)
                            }
                        }
                    }
                }
                .padding(spacing)
            }
        }
    }

    @ViewBuilder
    private func cell(row: Int, col: Int) -> some View {
        if let item = vocabulary.item(row: row, col: col) {
            Button {
                onTap(item)
            } label: {
                VStack(spacing: 4) {
                    // Symbol images arrive with the Mulberry set; text-only for now.
                    Text(item.label)
                        .font(.title2.weight(.semibold))
                        .minimumScaleFactor(0.5)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.accentColor.opacity(0.15))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.accentColor, lineWidth: 2))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.label)
            .accessibilityHint(Text("board.button.hint"))
            .accessibilityIdentifier("cell-\(item.id)")
        } else {
            Color.clear.accessibilityHidden(true)
        }
    }
}

#Preview {
    ContentView()
}
