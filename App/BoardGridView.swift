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
            WordButton(id: item.id,
                       label: item.label,
                       symbol: item.symbol,
                       source: item.source,
                       customPhoto: model.customPhoto(for: item.id),
                       isNegation: item.isNegation,
                       fill: model.fillColour(for: item),
                       text: model.textColour,
                       onTap: { model.select(item) })
        } else {
            // Masked or unused seat: keeps its place so other cells never move.
            Color.clear.accessibilityHidden(true)
        }
    }
}

/// US-07: Fringe folder page. Selecting a word speaks/adds it and stays on this page.
/// Each cell is at least `minTargetSize` square; scrolls vertically when a folder has many words.
struct FringeGridView: View {
    let folder: FringeFolder
    @ObservedObject var model: BoardViewModel

    var body: some View {
        GeometryReader { proxy in
            let spacing = BoardMetrics.spacing
            let columnsCount = max(4, min(model.preset.size, 6))
            let totalSpacing = spacing * CGFloat(columnsCount - 1)
            let cellWidth = max(BoardMetrics.minTargetSize,
                                (proxy.size.width - totalSpacing) / CGFloat(columnsCount))
            let cellHeight = max(BoardMetrics.minTargetSize, min(cellWidth, 128))
            let columns = Array(repeating: GridItem(.fixed(cellWidth), spacing: spacing), count: columnsCount)

            ScrollView(.vertical) {
                LazyVGrid(columns: columns, spacing: spacing) {
                    ForEach(folder.words) { word in
                        WordButton(id: word.id,
                                   label: word.label,
                                   symbol: word.symbol,
                                   source: word.source,
                                   customPhoto: model.customPhoto(for: word.id),
                                   isNegation: word.isNegation,
                                   fill: model.fillColour(for: word, in: folder),
                                   text: model.textColour,
                                   onTap: { model.select(word) })
                            .frame(width: cellWidth, height: cellHeight)
                    }
                }
            }
        }
    }
}

struct WordButton: View {
    let id: String
    let label: String
    let symbol: String?
    let source: SymbolSource
    let customPhoto: UIImage?
    let isNegation: Bool
    let fill: Color
    let text: Color
    let onTap: () -> Void

    init(id: String,
         label: String,
         symbol: String?,
         source: SymbolSource,
         customPhoto: UIImage? = nil,
         isNegation: Bool = false,
         fill: Color,
         text: Color,
         onTap: @escaping () -> Void) {
        self.id = id
        self.label = label
        self.symbol = symbol
        self.source = source
        self.customPhoto = customPhoto
        self.isNegation = isNegation
        self.fill = fill
        self.text = text
        self.onTap = onTap
    }

    init(item: BoardItem,
         customPhoto: UIImage? = nil,
         fill: Color,
         text: Color,
         onTap: @escaping () -> Void) {
        self.init(id: item.id,
                  label: item.label,
                  symbol: item.symbol,
                  source: item.source,
                  customPhoto: customPhoto,
                  isNegation: item.isNegation,
                  fill: fill,
                  text: text,
                  onTap: onTap)
    }

    private var showsTextOnly: Bool {
        customPhoto == nil && source == .text
    }

    private var borderWidth: CGFloat {
        if isNegation { return BoardMetrics.negationBorderWidth }
        return showsTextOnly ? BoardMetrics.textOnlyBorderWidth : BoardMetrics.standardBorderWidth
    }

    private var borderColour: Color {
        if isNegation { return Color(red: 0.10, green: 0.10, blue: 0.10) }
        return Color.black.opacity(showsTextOnly ? 0.55 : 0.4)
    }

    var body: some View {
        Button(action: onTap) {
            Group {
                if showsTextOnly {
                    // Deliberate text-only cell: the word itself is the symbol.
                    // Large bold type on the Fitzgerald colour, so position and colour carry the motor plan.
                    Text(verbatim: label)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(text)
                        .minimumScaleFactor(0.4)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 6)
                } else {
                    VStack(spacing: 4) {
                        if let customPhoto {
                            Image(uiImage: customPhoto)
                                .resizable()
                                .scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .accessibilityHidden(true)
                        } else if let symbol, UIImage(named: symbol) != nil {
                            Image(symbol)
                                .resizable()
                                .scaledToFit()
                                .accessibilityHidden(true)
                        }
                        Text(verbatim: label)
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
                .stroke(borderColour, lineWidth: borderWidth))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityHint(Text("board.button.hint"))
        .accessibilityIdentifier("cell-\(id)")
    }
}
