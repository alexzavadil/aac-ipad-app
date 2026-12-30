import PhotosUI
import SwiftUI
import UIKit

/// US-15: Add personal words to fringe folders without moving core words,
/// and hide or unhide any core or fringe word (leaving blank seats so neighbours never shift).
struct PersonalWordsView: View {
    let vocabulary: VocabularyData
    @ObservedObject var personalVocabulary: PersonalVocabularyStore
    @ObservedObject var photos: CustomPhotoStore

    @State private var showingAddSheet = false
    @State private var hideFilter = ""

    var body: some View {
        List {
            Section {
                Button {
                    showingAddSheet = true
                } label: {
                    Label("Add personal word", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("add-personal-word-button")
            } footer: {
                Text("Personal words are added to fringe folders (such as People or Food and drink). Core home-board words are never moved or deleted.")
            }

            if !personalVocabulary.personalWords.isEmpty {
                Section("Added personal words") {
                    ForEach(personalVocabulary.personalWords) { word in
                        HStack(spacing: 12) {
                            wordThumbnail(id: word.id, symbol: word.symbol, label: word.label)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: word.label)
                                    .font(.headline)
                                Text(verbatim: folderName(for: word.folderID))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                try? photos.removePhoto(for: word.id)
                                try? personalVocabulary.removePersonalWord(id: word.id)
                            } label: {
                                Image(systemName: "trash")
                                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                            }
                            .buttonStyle(.bordered)
                            .accessibilityLabel("Delete \(word.label)")
                        }
                        .frame(minHeight: BoardMetrics.minTargetSize)
                    }
                }
            }

            Section {
                TextField("Filter words to hide or show", text: $hideFilter)
                    .frame(minHeight: BoardMetrics.minTargetSize)
                    .accessibilityIdentifier("hide-words-filter")

                ForEach(filteredCoreItems) { item in
                    hideToggleRow(id: item.id, label: item.label, location: "Home board")
                }

                ForEach(filteredFringeEntries, id: \.id) { entry in
                    hideToggleRow(id: entry.id, label: entry.label, location: entry.folderLabel)
                }
            } header: {
                Text("Hide or show buttons")
            } footer: {
                Text("Hiding a button leaves a blank seat so other words stay in the exact same spot. Bundled core words cannot be deleted.")
            }
        }
        .navigationTitle("Personal words & hiding")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingAddSheet) {
            AddPersonalWordSheet(vocabulary: vocabulary,
                                 personalVocabulary: personalVocabulary,
                                 photos: photos)
        }
    }

    private func hideToggleRow(id: String, label: String, location: String) -> some View {
        let isHidden = personalVocabulary.isHidden(id)
        return Toggle(isOn: Binding(
            get: { !isHidden },
            set: { visible in try? personalVocabulary.setHidden(!visible, for: id) }
        )) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: label)
                    .font(.headline)
                Text(verbatim: location)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minHeight: BoardMetrics.minTargetSize)
        .accessibilityLabel("\(label), \(location)")
    }

    private var filteredCoreItems: [BoardItem] {
        let q = hideFilter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let items = vocabulary.board.items.filter { $0.folder == CoreBoard.homeFolder }
        guard !q.isEmpty else { return items }
        return items.filter { $0.label.lowercased().contains(q) }
    }

    private struct FringeEntry {
        let id: String
        let label: String
        let folderLabel: String
    }

    private var filteredFringeEntries: [FringeEntry] {
        let q = hideFilter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var out: [FringeEntry] = []
        for folder in vocabulary.fringe.folders {
            for word in folder.words {
                if q.isEmpty || word.label.lowercased().contains(q) || folder.label.lowercased().contains(q) {
                    out.append(FringeEntry(id: word.id, label: word.label, folderLabel: folder.label))
                }
            }
            for pw in personalVocabulary.words(inFolder: folder.id) {
                if q.isEmpty || pw.label.lowercased().contains(q) || folder.label.lowercased().contains(q) {
                    out.append(FringeEntry(id: pw.id, label: pw.label, folderLabel: folder.label))
                }
            }
        }
        return out
    }

    private func folderName(for folderID: String) -> String {
        vocabulary.fringe.folders.first { $0.id == folderID }?.label ?? folderID
    }

    @ViewBuilder
    private func wordThumbnail(id: String, symbol: String?, label: String) -> some View {
        Group {
            if let custom = photos.image(for: id) {
                Image(uiImage: custom).resizable().scaledToFill()
            } else if let symbol, UIImage(named: symbol) != nil {
                Image(symbol).resizable().scaledToFit()
            } else {
                ZStack {
                    Color(.secondarySystemBackground)
                    Text(verbatim: String(label.prefix(2))).font(.caption.weight(.bold))
                }
            }
        }
        .frame(width: 48, height: 48)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// Sheet for adding a new personal word to a fringe folder (US-15 + US-16).
struct AddPersonalWordSheet: View {
    let vocabulary: VocabularyData
    @ObservedObject var personalVocabulary: PersonalVocabularyStore
    @ObservedObject var photos: CustomPhotoStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedFolderID: String
    @State private var label = ""
    @State private var spoken = ""
    @State private var selectedSymbol: String? = nil
    @State private var symbolQuery = ""
    @State private var pickerItem: PhotosPickerItem?
    @State private var capturedPhotoData: Data?
    @State private var showingCamera = false
    @State private var cameraNotice: String?

    private let mulberryChoices: [(id: String, asset: String)]

    init(vocabulary: VocabularyData,
         personalVocabulary: PersonalVocabularyStore,
         photos: CustomPhotoStore,
         initialLabel: String = "") {
        self.vocabulary = vocabulary
        self.personalVocabulary = personalVocabulary
        self.photos = photos
        let trimmed = initialLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        _label = State(initialValue: trimmed)
        _spoken = State(initialValue: trimmed)
        _selectedFolderID = State(initialValue: vocabulary.fringe.folders.first?.id ?? "people")
        let map = try? SymbolMap.loadBundled()
        let items = (map?.mappings ?? [:])
            .compactMap { key, value -> (id: String, asset: String)? in
                guard value.source == .mulberry, let asset = value.asset else { return nil }
                return (key, asset)
            }
            .sorted { $0.id < $1.id }
        self.mulberryChoices = items
    }

    private var filteredMulberry: [(id: String, asset: String)] {
        let q = symbolQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return Array(mulberryChoices.prefix(30)) }
        return Array(mulberryChoices.filter { $0.id.lowercased().contains(q) }.prefix(40))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Word details") {
                    Picker("Folder", selection: $selectedFolderID) {
                        ForEach(vocabulary.fringe.folders) { folder in
                            Text(verbatim: folder.label).tag(folder.id)
                        }
                    }
                    .frame(minHeight: BoardMetrics.minTargetSize)

                    TextField("Button label (e.g. Grandma)", text: $label)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("personal-word-label")

                    TextField("Spoken text (optional, defaults to label)", text: $spoken)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("personal-word-spoken")
                }

                Section("Picture (optional)") {
                    if let capturedPhotoData, let uiImage = UIImage(data: capturedPhotoData) {
                        HStack(spacing: 12) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 64, height: 64)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            Text("Custom photo selected")
                            Spacer()
                            Button("Remove", role: .destructive) {
                                self.capturedPhotoData = nil
                            }
                            .frame(minHeight: BoardMetrics.minTargetSize)
                        }
                    }

                    PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                        Label("Choose from Photo Library", systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                    }

                    Button {
                        Task {
                            switch await CameraAccess.requestIfNeeded() {
                            case .authorized:
                                showingCamera = true
                            case .unavailable:
                                cameraNotice = "Camera is not available on this device. You can choose a photo from your library instead."
                            case .denied:
                                cameraNotice = "Camera access is turned off. Enable Camera for SC Talk in iPad Settings, or choose a photo from your library."
                            }
                        }
                    } label: {
                        Label("Take Photo with Camera", systemImage: "camera")
                            .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                    }

                    if let cameraNotice {
                        Text(verbatim: cameraNotice)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Or pick a Mulberry symbol") {
                    TextField("Search Mulberry symbols", text: $symbolQuery)
                        .frame(minHeight: BoardMetrics.minTargetSize)

                    if let selectedSymbol {
                        HStack {
                            if UIImage(named: selectedSymbol) != nil {
                                Image(selectedSymbol).resizable().scaledToFit().frame(width: 40, height: 40)
                            }
                            Text(verbatim: "Selected: \(selectedSymbol)")
                                .font(.subheadline)
                            Spacer()
                            Button("Clear") { self.selectedSymbol = nil }
                                .frame(minHeight: BoardMetrics.minTargetSize)
                        }
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(filteredMulberry, id: \.asset) { item in
                                Button {
                                    selectedSymbol = item.asset
                                    capturedPhotoData = nil
                                } label: {
                                    VStack(spacing: 4) {
                                        if UIImage(named: item.asset) != nil {
                                            Image(item.asset)
                                                .resizable()
                                                .scaledToFit()
                                                .frame(width: 40, height: 40)
                                        }
                                        Text(verbatim: item.id)
                                            .font(.caption2)
                                            .lineLimit(1)
                                    }
                                    .frame(width: 72, height: 68)
                                    .background(selectedSymbol == item.asset ? Color.accentColor.opacity(0.2) : Color(.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Add personal word")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveWord() }
                        .disabled(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("save-personal-word-button")
                }
            }
            .onChange(of: pickerItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        capturedPhotoData = data
                        selectedSymbol = nil
                    }
                    pickerItem = nil
                }
            }
            .fullScreenCover(isPresented: $showingCamera) {
                CameraPickerView(
                    onCapture: { data in
                        capturedPhotoData = data
                        selectedSymbol = nil
                        showingCamera = false
                    },
                    onCancel: { showingCamera = false }
                )
            }
        }
    }

    private func saveWord() {
        guard let added = try? personalVocabulary.addWord(folderID: selectedFolderID,
                                                          label: label,
                                                          spoken: spoken.isEmpty ? nil : spoken,
                                                          symbol: capturedPhotoData == nil ? selectedSymbol : nil) else {
            return
        }
        if let capturedPhotoData {
            try? photos.setPhoto(capturedPhotoData, for: added.id)
        }
        dismiss()
    }
}
