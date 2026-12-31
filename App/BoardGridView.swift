import SwiftUI
import UIKit

/// The home board, always laid out on the full 8x8 geometry (US-08 motor planning).
///
/// Every preset uses the same 8 columns and 8 rows, so a button keeps exactly the same size and
/// screen position at 4x4, 6x6 and 8x8. Cells outside the current preset (and hidden/empty seats)
/// are blank, non-interactive spaces that VoiceOver and Switch Control skip.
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
                       highContrast: model.settings.highContrastEnabled,
                       selectionMode: model.settings.selectionMode,
                       holdDuration: model.settings.holdDurationSeconds,
                       onTap: { model.select(item) })
        } else {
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
        needsScrolling = fittedWidth < minimum - 0.01 || fittedHeight < minimum - 0.01
    }
}

/// Pure paging math for folder/fringe & subfolder pages using the exact same 8x8 = 64-cell geometry as Home.
struct FringePageLayout: Equatable {
    static let cellsPerPage = BoardMetrics.fullBoardSize * BoardMetrics.fullBoardSize
    static let slotsPerPage = cellsPerPage

    let totalWords: Int
    let pageCount: Int

    init(totalWords: Int) {
        self.totalWords = max(0, totalWords)
        self.pageCount = Self.pageCount(forItemCount: self.totalWords)
    }

    static func pageCount(forItemCount count: Int) -> Int {
        max(1, (max(0, count) + cellsPerPage - 1) / cellsPerPage)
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

    /// Global slot index for (row, column) on the given 0-based page, or nil if beyond `totalWords`.
    func wordIndex(page: Int, row: Int, column: Int) -> Int? {
        let safePage = Self.clampedPage(page, itemCount: totalWords)
        let index = safePage * Self.cellsPerPage + Self.itemIndex(row: row, column: column)
        return index < totalWords ? index : nil
    }
}

/// One slot on a fringe folder page: either a user-created subfolder tile or a word tile.
enum FringeGridSlot {
    case subfolder(PersonalSubfolder)
    case word(FringeWord)
}

/// US-07 & US-23: Fringe folder grid using the EXACT same 8x8 cell size and spacing as the Home board.
/// User-created subfolders appear first as folder-styled tiles, followed by the folder's words.
/// Hidden subfolders and hidden words leave blank masked seats so neighbours never shift.
struct FringeGridView: View {
    @ObservedObject var model: BoardViewModel
    let folder: FringeFolder
    @State private var currentPage = 0

    var body: some View {
        let subfolders = model.subfolders(in: folder)
        let words = model.words(in: folder)
        let slots: [FringeGridSlot] = subfolders.map { .subfolder($0) } + words.map { .word($0) }
        let paging = FringePageLayout(totalWords: slots.count)

        VStack(spacing: BoardMetrics.spacing) {
            GeometryReader { proxy in
                let layout = BoardGridLayout(available: proxy.size)
                if layout.needsScrolling {
                    ScrollView([.vertical, .horizontal]) {
                        grid(slots: slots, paging: paging, layout: layout)
                    }
                } else {
                    grid(slots: slots, paging: paging, layout: layout)
                        .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                }
            }

            if paging.pageCount > 1 {
                HStack(spacing: 12) {
                    Button {
                        currentPage = max(0, currentPage - 1)
                    } label: {
                        Label("Previous", systemImage: "chevron.left")
                            .font(.headline)
                            .frame(minWidth: 120, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .disabled(currentPage == 0)
                    .accessibilityIdentifier("fringe-prev-page")

                    Text(verbatim: "Page \(currentPage + 1) of \(paging.pageCount)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Button {
                        currentPage = min(paging.pageCount - 1, currentPage + 1)
                    } label: {
                        Label("Next", systemImage: "chevron.right")
                            .font(.headline)
                            .frame(minWidth: 120, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .disabled(currentPage >= paging.pageCount - 1)
                    .accessibilityIdentifier("fringe-next-page")
                }
            }
        }
        .onChange(of: folder.id) { _, _ in
            currentPage = 0
        }
    }

    private func grid(slots: [FringeGridSlot], paging: FringePageLayout, layout: BoardGridLayout) -> some View {
        VStack(alignment: .leading, spacing: BoardMetrics.spacing) {
            ForEach(0..<BoardMetrics.fullBoardSize, id: \.self) { row in
                HStack(spacing: BoardMetrics.spacing) {
                    ForEach(0..<BoardMetrics.fullBoardSize, id: \.self) { column in
                        slotCell(slots: slots, paging: paging, row: row, column: column)
                            .frame(width: layout.cellWidth, height: layout.cellHeight)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func slotCell(slots: [FringeGridSlot], paging: FringePageLayout, row: Int, column: Int) -> some View {
        if let idx = paging.wordIndex(page: currentPage, row: row, column: column) {
            switch slots[idx] {
            case .subfolder(let subfolder):
                if model.isWordHidden(subfolder.id) {
                    Color.clear
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                } else {
                    SubfolderButton(subfolder: subfolder,
                                    customPhoto: model.customPhoto(for: subfolder.id),
                                    fill: model.fillColour(for: folder),
                                    text: model.textColour,
                                    highContrast: model.settings.highContrastEnabled,
                                    onTap: { model.openSubfolder(subfolder) })
                }
            case .word(let word):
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
                               highContrast: model.settings.highContrastEnabled,
                               selectionMode: model.settings.selectionMode,
                               holdDuration: model.settings.holdDurationSeconds,
                               onTap: { model.select(word, in: folder) })
                }
            }
        } else {
            Color.clear
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// US-23: Subfolder grid using the exact same 8x8 cell size, spacing, and paging as the Home and Fringe grids.
struct SubfolderGridView: View {
    @ObservedObject var model: BoardViewModel
    let folder: FringeFolder
    let subfolder: PersonalSubfolder
    @State private var currentPage = 0

    var body: some View {
        let words = model.words(in: subfolder)
        let paging = FringePageLayout(totalWords: words.count)

        VStack(spacing: BoardMetrics.spacing) {
            if words.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "folder")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                    Text(verbatim: "\(subfolder.label) has no words yet.")
                        .font(.title3.weight(.semibold))
                    Text("Unlock Settings → Personal words & subfolders to add words here.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else {
                GeometryReader { proxy in
                    let layout = BoardGridLayout(available: proxy.size)
                    if layout.needsScrolling {
                        ScrollView([.vertical, .horizontal]) {
                            grid(words: words, paging: paging, layout: layout)
                        }
                    } else {
                        grid(words: words, paging: paging, layout: layout)
                            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                    }
                }
            }

            if paging.pageCount > 1 {
                HStack(spacing: 12) {
                    Button {
                        currentPage = max(0, currentPage - 1)
                    } label: {
                        Label("Previous", systemImage: "chevron.left")
                            .font(.headline)
                            .frame(minWidth: 120, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .disabled(currentPage == 0)

                    Text(verbatim: "Page \(currentPage + 1) of \(paging.pageCount)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Button {
                        currentPage = min(paging.pageCount - 1, currentPage + 1)
                    } label: {
                        Label("Next", systemImage: "chevron.right")
                            .font(.headline)
                            .frame(minWidth: 120, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .disabled(currentPage >= paging.pageCount - 1)
                }
            }
        }
        .onChange(of: subfolder.id) { _, _ in
            currentPage = 0
        }
    }

    private func grid(words: [FringeWord], paging: FringePageLayout, layout: BoardGridLayout) -> some View {
        VStack(alignment: .leading, spacing: BoardMetrics.spacing) {
            ForEach(0..<BoardMetrics.fullBoardSize, id: \.self) { row in
                HStack(spacing: BoardMetrics.spacing) {
                    ForEach(0..<BoardMetrics.fullBoardSize, id: \.self) { column in
                        wordCell(words: words, paging: paging, row: row, column: column)
                            .frame(width: layout.cellWidth, height: layout.cellHeight)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func wordCell(words: [FringeWord], paging: FringePageLayout, row: Int, column: Int) -> some View {
        if let idx = paging.wordIndex(page: currentPage, row: row, column: column) {
            let word = words[idx]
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
                           highContrast: model.settings.highContrastEnabled,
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

/// US-23: Folder-styled tile for a user-created subfolder on a fringe page.
/// Matches the exact 8x8 button size while showing a clear folder tab badge so it is distinct from speaking words.
struct SubfolderButton: View {
    let subfolder: PersonalSubfolder
    let customPhoto: UIImage?
    let fill: Color
    let text: Color
    let highContrast: Bool
    let onTap: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var style: TileStyle {
        BoardTheme.tileStyle(baseFill: fill,
                             baseText: text,
                             colorScheme: colorScheme,
                             highContrast: highContrast,
                             isNegation: false,
                             showsTextOnly: false)
    }

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 0) {
                    if let accentBar = style.accentBar {
                        accentBar.frame(height: highContrast ? 6 : 4)
                    }
                    VStack(spacing: 2) {
                        if let customPhoto {
                            Image(uiImage: customPhoto)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .accessibilityHidden(true)
                        } else if let symbol = subfolder.symbol, UIImage(named: symbol) != nil {
                            symbolImage(symbol)
                                .accessibilityHidden(true)
                        } else {
                            Image(systemName: "folder.fill")
                                .font(.title2)
                                .foregroundStyle(style.text)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .accessibilityHidden(true)
                        }
                        Text(verbatim: subfolder.label)
                            .font(.callout.weight(.bold))
                            .foregroundStyle(style.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    .padding(4)
                }

                // Clear folder badge in the top-right corner
                Image(systemName: "folder.fill")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(colorScheme == .dark ? .black : .white)
                    .padding(4)
                    .background(colorScheme == .dark ? fill : Color.black.opacity(0.7))
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .padding(4)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(style.background)
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(style.border, style: StrokeStyle(lineWidth: max(style.borderWidth, 3))))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(subfolder.label) folder")
        .accessibilityHint("Opens the \(subfolder.label) subfolder")
        .accessibilityIdentifier("subfolder-\(subfolder.id)")
    }

    @ViewBuilder
    private func symbolImage(_ name: String) -> some View {
        if style.usesLightSymbolPlate {
            Image(name)
                .resizable()
                .scaledToFit()
                .padding(3)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Image(name)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
    let highContrast: Bool
    let selectionMode: SelectionMode
    let holdDuration: Double
    let onTap: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHolding = false

    init(id: String,
         label: String,
         symbol: String?,
         source: SymbolSource,
         customPhoto: UIImage? = nil,
         isNegation: Bool = false,
         fill: Color,
         text: Color,
         highContrast: Bool = false,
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
        self.highContrast = highContrast
        self.selectionMode = selectionMode
        self.holdDuration = holdDuration
        self.onTap = onTap
    }

    init(item: BoardItem,
         customPhoto: UIImage? = nil,
         fill: Color,
         text: Color,
         highContrast: Bool = false,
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
                  highContrast: highContrast,
                  selectionMode: selectionMode,
                  holdDuration: holdDuration,
                  onTap: onTap)
    }

    private var showsTextOnly: Bool {
        customPhoto == nil && source == .text
    }

    private var style: TileStyle {
        BoardTheme.tileStyle(baseFill: fill,
                             baseText: text,
                             colorScheme: colorScheme,
                             highContrast: highContrast,
                             isNegation: isNegation,
                             showsTextOnly: showsTextOnly)
    }

    private var borderWidth: CGFloat {
        if isHolding { return max(style.borderWidth, 5) }
        return style.borderWidth
    }

    private var borderColour: Color {
        if isHolding { return Color.accentColor }
        return style.border
    }

    @ViewBuilder
    private var tileContent: some View {
        VStack(spacing: 0) {
            if let accentBar = style.accentBar {
                accentBar.frame(height: highContrast ? 6 : 4)
            }
            Group {
                if showsTextOnly {
                    Text(verbatim: label)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(style.text)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.55)
                        .padding(6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 2) {
                        if let customPhoto {
                            Image(uiImage: customPhoto)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .accessibilityHidden(true)
                        } else if let symbol, UIImage(named: symbol) != nil {
                            if style.usesLightSymbolPlate {
                                // White rounded plate ensures black-line Mulberry & original symbols stay 100% visible in Dark Mode.
                                Image(symbol)
                                    .resizable()
                                    .scaledToFit()
                                    .padding(3)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 7))
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .accessibilityHidden(true)
                            } else {
                                Image(symbol)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .accessibilityHidden(true)
                            }
                        }
                        Text(verbatim: label)
                            .font(.callout.weight(highContrast ? .bold : .semibold))
                            .foregroundStyle(style.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    .padding(4)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(style.background)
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
            .accessibilityHint(AppText.boardButtonHint.text)
            .accessibilityIdentifier("cell-\(id)")
        } else {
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
