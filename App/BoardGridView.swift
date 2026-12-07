import SwiftUI
import UIKit

/// A fixed-position grid for the current preset. Each cell is at least `minTargetSize` square;
/// if the screen is too small the grid scrolls instead of shrinking the buttons.
/// Cells are laid out row by row, so Switch Control and VoiceOver follow the spatial order.
struct BoardGridView: View {
    @ObservedObject var model: BoardViewModel

    var body: some View {
        GeometryReader { proxy in
            let spacing = BoardMetrics.spacing
            let count = model.preset.size
            let side = CGFloat(count)
            let cellWidth = max(BoardMetrics.minTargetSize,
                                (proxy.size.width - spacing * (side - 1)) / side)
            let cellHeight = max(BoardMetrics.minTargetSize,
                                 (proxy.size.height - spacing * (side - 1)) / side)

            ScrollView(.vertical) {
                VStack(spacing: spacing) {
                    ForEach(0..<count, id: \.self) { row in
                        HStack(spacing: spacing) {
                            ForEach(0..<count, id: \.self) { column in
                                cell(row: row, column: column)
                                    .frame(width: cellWidth, height: cellHeight)
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func cell(row: Int, column: Int) -> some View {
        if let item = model.item(row: row, column: column) {
            WordButton(item: item,
                       fill: model.fillColour(for: item),
                       text: model.textColour,
                       onTap: { model.select(item) })
        } else {
            // Masked or unused seat: keeps its place so other cells never move.
            Color.clear.accessibilityHidden(true)
        }
    }
}

struct WordButton: View {
    let item: BoardItem
    let fill: Color
    let text: Color
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Group {
                if item.source == .text {
                    // Deliberate text-only cell: the word itself is the symbol.
                    // Large bold type on the Fitzgerald colour, so position and colour carry the motor plan.
                    Text(verbatim: item.label)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(text)
                        .minimumScaleFactor(0.4)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 6)
                } else {
                    VStack(spacing: 4) {
                        if let symbol = item.symbol, UIImage(named: symbol) != nil {
                            Image(symbol)
                                .resizable()
                                .scaledToFit()
                                .accessibilityHidden(true)
                        }
                        Text(verbatim: item.label)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(text)
                            .minimumScaleFactor(0.5)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .padding(4)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(fill)
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(Color.black.opacity(item.source == .text ? 0.55 : 0.4),
                        lineWidth: item.source == .text ? 3 : 2))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.label)
        .accessibilityHint(Text("board.button.hint"))
        .accessibilityIdentifier("cell-\(item.id)")
    }
}
