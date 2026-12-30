import SwiftUI
import UIKit

/// The home board, always laid out on the full 8x8 geometry (US-08 motor planning).
///
/// Every preset uses the same 8 columns and 8 rows, so a button keeps exactly the same size and
/// screen position at 4x4, 6x6 and 8x8. Cells outside the current preset (and hidden/empty seats)
/// are blank, non-interactive spaces that VoiceOver and Switch Control skip.
///
/// Each cell is at least `minTargetSize` square. The cells share the available space evenly, so the
/// board fills the screen without scrolling whenever 8 rows and 8 columns of 60 pt fit. Only if the
/// screen is too small for that does the grid keep 60 pt cells and scroll instead of shrinking them.
/// Cells are laid out row by row, so Switch Control and VoiceOver follow the spatial order.
struct BoardGridView: View {
    @ObservedObject var model: BoardViewModel

    var body: some View {
        GeometryReader { proxy in
            let layout = BoardGridLayout(available: proxy.size)
            if layout.needsScrolling {
                ScrollView([.vertical, .horizontal]) {
                    grid(layout)
                }
            } else {
                grid(layout)
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            }
        }
    }

    private func grid(_ layout: BoardGridLayout) -> some View {
        VStack(alignment: .leading, spacing: BoardMetrics.spacing) {
            ForEach(0..<BoardMetrics.fullBoardSize, id: \.self) { row in
                HStack(spacing: BoardMetrics.spacing) {
                    ForEach(0..<BoardMetrics.fullBoardSize, id: \.self) { column in
                        cell(row: row, column: column)
                            .frame(width: layout.cellWidth, height: layout.cellHeight)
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
                       selectionMode: model.settings.selectionMode,
                       holdDuration: model.settings.holdDurationSeconds,
                       onTap: { model.select(item) })
        } else {
            // Masked, hidden, or unused seat: keeps its place so other cells never move. Not a button,
            // so it cannot be tapped, and hidden from VoiceOver and Switch Control.
            Color.clear
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Cell sizes for the fixed 8x8 home board inside a given area.
struct BoardGridLayout: Equatable {
    let cellWidth: CGFloat
    let cellHeight: CGFloat
    /// True only when even 60 pt cells cannot fit, so the grid must scroll.
    let needsScrolling: Bool

    init(available: CGSize,
         dimension: Int = BoardMetrics.fullBoardSize,
         spacing: CGFloat = BoardMetrics.spacing,
         minimum: CGFloat = BoardMetrics.minTargetSize) {
        let gaps = spacing * CGFloat(max(dimension - 1, 0))
        let fittedWidth = (available.width - gaps) / CGFloat(dimension)
        let fittedHeight = (available.height - gaps) / CGFloat(dimension)
        cellWidth = max(minimum, fittedWidth)
        cellHeight = max(minimum, fittedHeight)
        // Allow a hair of rounding error before deciding to scroll.
        needsScrolling = fittedWidth < minimum - 0.01 || fittedHeight < minimum - 0.01
    }
}

/// Pure paging math for folder/fringe pages using the exact same 8x8 = 64-cell geometry as Home.
struct FringePageLayout {
    static let cellsPerPage = BoardMetrics.fullBoardSize * BoardMetrics.fullBoardSize

    static func pageCount(forItemCount count: Int) -> Int {
        max(1, (count + cellsPerPage - 1) / cellsPerPage)
    }

    static func clampedPage(_ page: Int, itemCount: Int) -> Int {
        let total = pageCount(forItemCount: itemCount)
        return min(max(page, 0), total - 1)
    }

    static func slice<T>(_ items: [T], page: Int) -> [T] {
        let safePage = clampedPage(page, itemCount: items.count)
        let start = safePage * cellsPerPage
        guard start < items.count else { return [] }
        let end = min(start + cellsPerPage, items.count)
        return Array(items[start..<end])
    }

    static func itemIndex(row: Int, column: Int) -> Int {
        row * BoardMetrics.fullBoardSize + column
    }
}

/// US-07: Fringe folder page using the EXACT same 8x8 button size, spacing, and grid geometry as the Home board.
/// Cells fill left-to-right, top-to-bottom. Hidden words leave blank, non-interactive seats so neighbours never shift (US-15).
/// If a folder has more than 64 words (e.g. after adding personal words), Previous / Next page controls appear (>= 60 pt).
struct FringeGridView: View {
    let folder: FringeFolder
    @ObservedObject var model: BoardViewModel
    @State private var currentPage = 0

    var body: some View {
        let allWords = model.words(in: folder)
        let totalPages = FringePageLayout.pageCount(forItemCount: allWords.count)
        let safePage = FringePageLayout.clampedPage(currentPage, itemCount: allWords.count)
        let pageWords = FringePageLayout.slice(allWords, page: safePage)

        VStack(spacing: BoardMetrics.spacing) {
            GeometryReader { proxy in
                let layout = BoardGridLayout(available: proxy.size)
                if layout.needsScrolling {
                    ScrollView([.vertical, .horizontal]) {
                        fringeGrid(layout: layout, words: pageWords)
                    }
                } else {
                    fringeGrid(layout: layout, words: pageWords)
                        .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                }
            }

            if totalPages > 1 {
                HStack(spacing: BoardMetrics.spacing) {
                    Button {
                        currentPage = max(0, safePage - 1)
                    } label: {
                        Label("Previous", systemImage: "chevron.left")
                            .font(.headline)
                            .frame(minWidth: 130, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .disabled(safePage == 0)
                    .accessibilityLabel("Previous page")
                    .accessibilityIdentifier("fringe-prev-page")

                    Spacer()

                    Text("Page \(safePage + 1) of \(totalPages)")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Page \(safePage + 1) of \(totalPages)")

                    Spacer()

                    Button {
                        currentPage = min(totalPages - 1, safePage + 1)
                    } label: {
                        Label("Next", systemImage: "chevron.right")
                            .font(.headline)
                            .frame(minWidth: 130, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .disabled(safePage >= totalPages - 1)
                    .accessibilityLabel("Next page")
                    .accessibilityIdentifier("fringe-next-page")
                }
                .accessibilityElement(children: .contain)
            }
        }
        .onChange(of: folder.id) { _, _ in
            currentPage = 0
        }
    }

    private func fringeGrid(layout: BoardGridLayout, words: [FringeWord]) -> some View {
        VStack(alignment: .leading, spacing: BoardMetrics.spacing) {
            ForEach(0..<BoardMetrics.fullBoardSize, id: \.self) { row in
                HStack(spacing: BoardMetrics.spacing) {
                    ForEach(0..<BoardMetrics.fullBoardSize, id: \.self) { column in
                        fringeCell(row: row, column: column, words: words)
                            .frame(width: layout.cellWidth, height: layout.cellHeight)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func fringeCell(row: Int, column: Int, words: [FringeWord]) -> some View {
        let index = FringePageLayout.itemIndex(row: row, column: column)
        if index < words.count {
            let word = words[index]
            if model.isWordHidden(word.id) {
                Color.clear
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            } else {
                WordButton(id: word.id,
                           label: word.label,
                           symbol: word.symbol,
                           source: word.source,
                           customPhoto: model.customPhoto(for: word.id),
                           isNegation: word.isNegation,
                           fill: model.fillColour(for: word, in: folder),
                           text: model.textColour,
                           selectionMode: model.settings.selectionMode,
                           holdDuration: model.settings.holdDurationSeconds,
                           onTap: { model.select(word, in: folder) })
            }
        } else {
            Color.clear
                .allowsHitTesting(false)
                .accessibilityHidden(true)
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
    let selectionMode: SelectionMode
    let holdDuration: Double
    let onTap: () -> Void

    @State private var isHolding = false

    init(id: String,
         label: String,
         symbol: String?,
         source: SymbolSource,
         customPhoto: UIImage? = nil,
         isNegation: Bool = false,
         fill: Color,
         text: Color,
         selectionMode: SelectionMode = .tap,
         holdDuration: Double = AppSettings.defaultHoldDurationSeconds,
         onTap: @escaping () -> Void) {
        self.id = id
        self.label = label
        self.symbol = symbol
        self.source = source
        self.customPhoto = customPhoto
        self.isNegation = isNegation
        self.fill = fill
        self.text = text
        self.selectionMode = selectionMode
        self.holdDuration = holdDuration
        self.onTap = onTap
    }

    init(item: BoardItem,
         customPhoto: UIImage? = nil,
         fill: Color,
         text: Color,
         selectionMode: SelectionMode = .tap,
         holdDuration: Double = AppSettings.defaultHoldDurationSeconds,
         onTap: @escaping () -> Void) {
        self.init(id: item.id,
                  label: item.label,
                  symbol: item.symbol,
                  source: item.source,
                  customPhoto: customPhoto,
                  isNegation: item.isNegation,
                  fill: fill,
                  text: text,
                  selectionMode: selectionMode,
                  holdDuration: holdDuration,
                  onTap: onTap)
    }

    private var showsTextOnly: Bool {
        customPhoto == nil && source == .text
    }

    private var borderWidth: CGFloat {
        if isHolding { return max(BoardMetrics.negationBorderWidth, 5) }
        if isNegation { return BoardMetrics.negationBorderWidth }
        return showsTextOnly ? BoardMetrics.textOnlyBorderWidth : BoardMetrics.standardBorderWidth
    }

    private var borderColour: Color {
        if isHolding { return Color.accentColor }
        if isNegation { return Color(red: 0.10, green: 0.10, blue: 0.10) }
        return Color.black.opacity(showsTextOnly ? 0.55 : 0.4)
    }

    @ViewBuilder
    private var tileContent: some View {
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
        .scaleEffect(isHolding ? 0.96 : 1.0)
        .animation(.easeInOut(duration: 0.1), value: isHolding)
        .contentShape(Rectangle())
    }

    var body: some View {
        if selectionMode == .tap {
            Button(action: onTap) {
                tileContent
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
            .accessibilityHint(Text("board.button.hint"))
            .accessibilityIdentifier("cell-\(id)")
        } else {
            // US-22: Press-and-hold selection for touch users, with standard accessibilityAction
            // so VoiceOver, Switch Control, and Touch Accommodations remain fully accessible.
            tileContent
                .onLongPressGesture(minimumDuration: holdDuration,
                                    maximumDistance: 30,
                                    pressing: { pressing in isHolding = pressing },
                                    perform: {
                                        isHolding = false
                                        onTap()
                                    })
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(label)
                .accessibilityHint(Text("Press and hold to add this word to the message"))
                .accessibilityAction { onTap() }
                .accessibilityIdentifier("cell-\(id)")
        }
    }
}
