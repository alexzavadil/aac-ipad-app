import PhotosUI
import SwiftUI
import UIKit

/// US-16: Replace the picture on any existing core, fringe, or personal button (including feelings)
/// with a photo from the Photo Library or Camera stored locally on this device only.
/// Bundled seats never move, text labels stay visible, and Reset restores the bundled symbol or text.
struct CustomPhotosView: View {
    let vocabulary: VocabularyData
    @ObservedObject var photos: CustomPhotoStore
    var personalVocabulary: PersonalVocabularyStore?

    @State private var searchText = ""

    var body: some View {
        List {
            Section {
                Text("Choose a photo from your library or take one with the camera to replace any button's picture. Photos stay on this iPad only and are never uploaded. Button labels always stay visible.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let personalWords = filteredPersonalWords, !personalWords.isEmpty {
                Section("Personal words") {
                    ForEach(personalWords) { word in
                        CustomPhotoRow(buttonID: word.id,
                                       label: word.label,
                                       bundledSymbol: word.symbol,
                                       photos: photos)
                    }
                }
            }

            Section("Home board (core words)") {
                ForEach(filteredCoreItems) { item in
                    CustomPhotoRow(buttonID: item.id,
                                   label: item.label,
                                   bundledSymbol: item.symbol,
                                   photos: photos)
                }
            }

            ForEach(vocabulary.fringe.folders) { folder in
                let words = filteredWords(in: folder)
                if !words.isEmpty {
                    Section(folder.label) {
                        ForEach(words) { word in
                            CustomPhotoRow(buttonID: word.id,
                                           label: word.label,
                                           bundledSymbol: word.symbol,
                                           photos: photos)
                        }
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "Filter buttons")
        .navigationTitle(AppText.settingsCustomPhotos.text)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var filteredPersonalWords: [PersonalWord]? {
        guard let words = personalVocabulary?.personalWords else { return nil }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return words }
        return words.filter { $0.label.lowercased().contains(query) }
    }

    private var filteredCoreItems: [BoardItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return vocabulary.board.items }
        return vocabulary.board.items.filter { $0.label.lowercased().contains(query) }
    }

    private func filteredWords(in folder: FringeFolder) -> [FringeWord] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return folder.words }
        return folder.words.filter { $0.label.lowercased().contains(query) }
    }
}

private struct CustomPhotoRow: View {
    let buttonID: String
    let label: String
    let bundledSymbol: String?
    @ObservedObject var photos: CustomPhotoStore

    @State private var pickerItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var cameraNotice: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                thumbnail
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.black.opacity(0.25), lineWidth: 1))

                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: label)
                        .font(.headline)
                    if photos.hasCustomPhoto(for: buttonID) {
                        Text("Custom photo on device")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                    Label("Library", systemImage: "photo")
                        .labelStyle(.iconOnly)
                        .font(.title3)
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Choose photo from library for \(label)")
                .accessibilityIdentifier("photo-pick-\(buttonID)")

                Button {
                    Task {
                        switch await CameraAccess.requestIfNeeded() {
                        case .authorized:
                            showingCamera = true
                        case .unavailable:
                            cameraNotice = "Camera is not available on this device. Use the Photo Library button instead."
                        case .denied:
                            cameraNotice = "Camera access is off. Enable Camera for SC Talk in iPad Settings, or use the Photo Library button."
                        }
                    }
                } label: {
                    Image(systemName: "camera")
                        .font(.title3)
                        .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Take photo with camera for \(label)")
                .accessibilityIdentifier("camera-pick-\(buttonID)")

                if photos.hasCustomPhoto(for: buttonID) {
                    Button(role: .destructive) {
                        try? photos.removePhoto(for: buttonID)
                    } label: {
                        Text("Reset")
                            .frame(minWidth: BoardMetrics.minTargetSize, minHeight: BoardMetrics.minTargetSize)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Reset picture for \(label)")
                    .accessibilityIdentifier("photo-reset-\(buttonID)")
                }
            }
            .frame(minHeight: BoardMetrics.minTargetSize)

            if let cameraNotice {
                Text(verbatim: cameraNotice)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .onChange(of: pickerItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    try? photos.setPhoto(data, for: buttonID)
                }
                pickerItem = nil
            }
        }
        .fullScreenCover(isPresented: $showingCamera) {
            CameraPickerView(
                onCapture: { data in
                    try? photos.setPhoto(data, for: buttonID)
                    showingCamera = false
                },
                onCancel: { showingCamera = false }
            )
        }
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let custom = photos.image(for: buttonID) {
            Image(uiImage: custom)
                .resizable()
                .scaledToFill()
        } else if let bundledSymbol, UIImage(named: bundledSymbol) != nil {
            Image(bundledSymbol)
                .resizable()
                .scaledToFit()
        } else {
            ZStack {
                Color(.secondarySystemBackground)
                Text(verbatim: String(label.prefix(2)))
                    .font(.caption.weight(.bold))
            }
        }
    }
}
