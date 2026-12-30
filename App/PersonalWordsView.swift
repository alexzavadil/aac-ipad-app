import PhotosUI
import SwiftUI
import UIKit

/// US-15 & US-23: Caregiver view behind EditLock for managing personal words, subfolders inside fringe folders,
/// and hiding/unhiding buttons without ever shifting neighbours' positions.
struct PersonalWordsView: View {
    let vocabulary: VocabularyData
    @ObservedObject var personalVocabulary: PersonalVocabularyStore
    @ObservedObject var photos: CustomPhotoStore

    @State private var showingAddWord = false
    @State private var showingAddSubfolder = false
    @State private var renamingSubfolder: PersonalSubfolder?
    @State private var pendingDeleteSubfolder: PersonalSubfolder?
    @State private var hideFilter = ""

    var body: some View {
        List {
            // MARK: Subfolders (US-23)
            Section {
                Button {
                    showingAddSubfolder = true
                } label: {
                    Label("Create subfolder", systemImage: "folder.badge.plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                }
                .accessibilityIdentifier("create-subfolder-button")

                if personalVocabulary.subfolders.isEmpty {
                    Text("No subfolders yet. Create a subfolder inside any topic folder (for example, Food and drink › Fruit).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(personalVocabulary.subfolders) { subfolder in
                        let wordCount = personalVocabulary.words(inFolder: subfolder.id).count
                        HStack(spacing: 12) {
                            wordThumbnail(id: subfolder.id, symbol: subfolder.symbol, label: subfolder.label)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: subfolder.label)
                                    .font(.headline)
                                Text(verbatim: "\(folderName(for: subfolder.parentFolderID)) · \(wordCount) \(wordCount == 1 ? "word" : "words")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Rename") {
                                renamingSubfolder = subfolder
                            }
                            .buttonStyle(.bordered)
                            .frame(minHeight: BoardMetrics.minTargetSize)
                            .accessibilityIdentifier("rename-subfolder-\(subfolder.id)")

                            Button(role: .destructive) {
                                if wordCount > 0 {
                                    pendingDeleteSubfolder = subfolder
                                } else {
                                    try? personalVocabulary.removeSubfolder(id: subfolder.id)
                                    try? photos.removePhoto(for: subfolder.id)
                                }
                            } label: {
                                Image(systemName: "trash")
                                    .frame(minWidth: 44, minHeight: BoardMetrics.minTargetSize)
                            }
                            .buttonStyle(.bordered)
                            .accessibilityLabel("Delete subfolder \(subfolder.label)")
                            .accessibilityIdentifier("delete-subfolder-\(subfolder.id)")
                        }
                        .frame(minHeight: BoardMetrics.minTargetSize)
                    }
                }
            } header: {
                Text("Subfolders")
            } footer: {
                Text("Subfolders sit one level inside a topic folder so navigation stays simple.")
            }

            // MARK: Personal words (US-15)
            Section {
                Button {
                    showingAddWord = true
                } label: {
                    Label("Add personal word", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                }
                .accessibilityIdentifier("add-personal-word-button")

                if personalVocabulary.personalWords.isEmpty {
                    Text("No personal words yet. Add family names, favourite foods, pets, or local places into any topic folder or subfolder.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(personalVocabulary.personalWords) { word in
                        HStack(spacing: 12) {
                            wordThumbnail(id: word.id, symbol: word.symbol, label: word.label)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: word.label)
                                    .font(.headline)
                                Text(verbatim: locationName(for: word.folderID))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                try? personalVocabulary.removePersonalWord(id: word.id)
                                try? photos.removePhoto(for: word.id)
                            } label: {
                                Image(systemName: "trash")
                                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Delete \(word.label)")
                        }
                        .frame(minHeight: BoardMetrics.minTargetSize)
                    }
                }
            } header: {
                Text("Personal words")
            } footer: {
                Text("Personal words are placed in fringe folders or subfolders so core words on the Home board never move.")
            }

            // MARK: Hide or show buttons
            Section {
                TextField("Filter buttons to hide or show", text: $hideFilter)
                    .frame(minHeight: BoardMetrics.minTargetSize)
                    .accessibilityIdentifier("hide-words-filter")

                ForEach(filteredCoreItems) { item in
                    Toggle(isOn: hiddenBinding(for: item.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: item.label)
                            Text("Home board (row \(item.row + 1), col \(item.column + 1))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(minHeight: BoardMetrics.minTargetSize)
                }

                ForEach(filteredFringeEntries, id: \.id) { entry in
                    Toggle(isOn: hiddenBinding(for: entry.id)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: entry.label)
                            Text(verbatim: entry.folderLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(minHeight: BoardMetrics.minTargetSize)
                }
            } header: {
                Text("Hide or show buttons")
            } footer: {
                Text("Turn a switch ON to hide that button or subfolder. Hiding leaves a blank seat so neighbouring buttons never shift.")
            }
        }
        .navigationTitle("Personal words & subfolders")
        .sheet(isPresented: $showingAddWord) {
            AddPersonalWordSheet(vocabulary: vocabulary,
                                 personalVocabulary: personalVocabulary,
                                 photos: photos)
        }
        .sheet(isPresented: $showingAddSubfolder) {
            AddSubfolderSheet(vocabulary: vocabulary,
                              personalVocabulary: personalVocabulary,
                              photos: photos)
        }
        .sheet(item: $renamingSubfolder) { subfolder in
            RenameSubfolderSheet(subfolder: subfolder, personalVocabulary: personalVocabulary)
        }
        .alert("Delete subfolder?",
               isPresented: Binding(get: { pendingDeleteSubfolder != nil },
                                    set: { if !$0 { pendingDeleteSubfolder = nil } }),
               presenting: pendingDeleteSubfolder) { subfolder in
            Button("Delete subfolder and words", role: .destructive) {
                let wordIDs = personalVocabulary.words(inFolder: subfolder.id).map(\.id)
                try? personalVocabulary.removeSubfolder(id: subfolder.id)
                try? photos.removePhoto(for: subfolder.id)
                for wid in wordIDs { try? photos.removePhoto(for: wid) }
                pendingDeleteSubfolder = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDeleteSubfolder = nil
            }
        } message: { subfolder in
            let count = personalVocabulary.words(inFolder: subfolder.id).count
            Text("\(subfolder.label) contains \(count) personal \(count == 1 ? "word" : "words"). Deleting it will also remove those words.")
        }
    }

    private func hiddenBinding(for id: String) -> Binding<Bool> {
        Binding(
            get: { personalVocabulary.isHidden(id) },
            set: { newValue in try? personalVocabulary.setHidden(newValue, for: id) }
        )
    }

    private var filteredCoreItems: [BoardItem] {
        let q = hideFilter.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let items = vocabulary.board.items.sorted { ($0.row, $0.column) < ($1.row, $1.column) }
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
            for subfolder in personalVocabulary.subfolders(inFolder: folder.id) {
                let subLabel = "\(folder.label) › Subfolder"
                if q.isEmpty || subfolder.label.lowercased().contains(q) || folder.label.lowercased().contains(q) {
                    out.append(FringeEntry(id: subfolder.id, label: subfolder.label, folderLabel: subLabel))
                }
                let breadcrumb = "\(folder.label) › \(subfolder.label)"
                for pw in personalVocabulary.words(inFolder: subfolder.id) {
                    if q.isEmpty || pw.label.lowercased().contains(q) || breadcrumb.lowercased().contains(q) {
                        out.append(FringeEntry(id: pw.id, label: pw.label, folderLabel: breadcrumb))
                    }
                }
            }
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

    private func locationName(for targetID: String) -> String {
        if let subfolder = personalVocabulary.subfolder(id: targetID) {
            return "\(folderName(for: subfolder.parentFolderID)) › \(subfolder.label)"
        }
        return folderName(for: targetID)
    }

    @ViewBuilder
    private func wordThumbnail(id: String, symbol: String?, label: String) -> some View {
        Group {
            if let custom = photos.image(for: id) {
                Image(uiImage: custom).resizable().scaledToFill()
            } else if let symbol, UIImage(named: symbol) != nil {
                Image(symbol)
                    .resizable()
                    .scaledToFit()
                    .padding(3)
                    .background(Color.white)
            } else {
                ZStack {
                    Color(.secondarySystemBackground)
                    Text(verbatim: String(label.prefix(2))).font(.caption.weight(.bold))
                }
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

/// US-23: Sheet for creating a subfolder inside an existing fringe folder.
struct AddSubfolderSheet: View {
    let vocabulary: VocabularyData
    @ObservedObject var personalVocabulary: PersonalVocabularyStore
    @ObservedObject var photos: CustomPhotoStore
    @Environment(\.dismiss) private var dismiss

    @State private var parentFolderID: String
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
         photos: CustomPhotoStore) {
        self.vocabulary = vocabulary
        self.personalVocabulary = personalVocabulary
        self.photos = photos
        _parentFolderID = State(initialValue: vocabulary.fringe.folders.first?.id ?? "food-and-drink")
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
                Section("Subfolder details") {
                    Picker("Parent folder", selection: $parentFolderID) {
                        ForEach(vocabulary.fringe.folders) { folder in
                            Text(verbatim: folder.label).tag(folder.id)
                        }
                    }
                    .frame(minHeight: BoardMetrics.minTargetSize)

                    TextField("Subfolder name (e.g. Fruit)", text: $label)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("subfolder-name-field")

                    TextField("Spoken label (optional, defaults to name)", text: $spoken)
                        .frame(minHeight: BoardMetrics.minTargetSize)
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
                            Button("Remove", role: .destructive) { self.capturedPhotoData = nil }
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
                                cameraNotice = "Camera is not available on this device."
                            case .denied:
                                cameraNotice = "Camera access is turned off in iPad Settings."
                            }
                        }
                    } label: {
                        Label("Take Photo with Camera", systemImage: "camera")
                            .frame(maxWidth: .infinity, minHeight: BoardMetrics.minTargetSize, alignment: .leading)
                    }

                    if let cameraNotice {
                        Text(verbatim: cameraNotice).font(.caption).foregroundStyle(.secondary)
                    }
                }

                Section("Or pick a Mulberry symbol") {
                    TextField("Search Mulberry symbols", text: $symbolQuery)
                        .frame(minHeight: BoardMetrics.minTargetSize)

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
                                                .padding(2)
                                                .background(Color.white)
                                                .clipShape(RoundedRectangle(cornerRadius: 5))
                                                .frame(width: 40, height: 40)
                                        }
                                        Text(verbatim: item.id).font(.caption2).lineLimit(1)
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
            .navigationTitle("Create subfolder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") { saveSubfolder() }
                        .disabled(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                        .accessibilityIdentifier("save-subfolder-button")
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

    private func saveSubfolder() {
        guard let created = try? personalVocabulary.addSubfolder(
            parentFolderID: parentFolderID,
            label: label,
            spoken: spoken.isEmpty ? nil : spoken,
            symbol: capturedPhotoData == nil ? selectedSymbol : nil
        ) else { return }
        if let capturedPhotoData {
            try? photos.setPhoto(capturedPhotoData, for: created.id)
        }
        dismiss()
    }
}

/// US-23: Sheet for renaming an existing subfolder.
private struct RenameSubfolderSheet: View {
    let subfolder: PersonalSubfolder
    @ObservedObject var personalVocabulary: PersonalVocabularyStore
    @Environment(\.dismiss) private var dismiss

    @State private var label: String
    @State private var spoken: String

    init(subfolder: PersonalSubfolder, personalVocabulary: PersonalVocabularyStore) {
        self.subfolder = subfolder
        self.personalVocabulary = personalVocabulary
        _label = State(initialValue: subfolder.label)
        _spoken = State(initialValue: subfolder.spoken)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Subfolder name") {
                    TextField("Name", text: $label)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                    TextField("Spoken label (optional)", text: $spoken)
                        .frame(minHeight: BoardMetrics.minTargetSize)
                }
            }
            .navigationTitle("Rename subfolder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        try? personalVocabulary.renameSubfolder(id: subfolder.id,
                                                                newLabel: label,
                                                                newSpoken: spoken.isEmpty ? nil : spoken)
                        dismiss()
                    }
                    .disabled(label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
            }
        }
    }
}

/// Sheet for adding a new personal word to a fringe folder OR subfolder (US-15, US-16 & US-23).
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

    private struct FolderTarget: Identifiable {
        let id: String
        let title: String
    }

    private var folderTargets: [FolderTarget] {
        var out: [FolderTarget] = []
        for folder in vocabulary.fringe.folders {
            out.append(FolderTarget(id: folder.id, title: folder.label))
            for sub in personalVocabulary.subfolders(inFolder: folder.id) {
                out.append(FolderTarget(id: sub.id, title: "\(folder.label) › \(sub.label)"))
            }
        }
        return out
    }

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
                        ForEach(folderTargets) { target in
                            Text(verbatim: target.title).tag(target.id)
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
                                Image(selectedSymbol)
                                    .resizable()
                                    .scaledToFit()
                                    .padding(2)
                                    .background(Color.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 5))
                                    .frame(width: 40, height: 40)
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
                                                .padding(2)
                                                .background(Color.white)
                                                .clipShape(RoundedRectangle(cornerRadius: 5))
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
