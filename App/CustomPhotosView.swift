import PhotosUI
import SwiftUI
import UIKit

/// US-16: Replace the picture on any existing core or fringe button (including feelings)
/// with a photo from this iPad. Photos stay on the device and leave bundled seats unchanged.
/// Reachable only behind `EditLock.isUnlocked` in Settings.
struct CustomPhotosView: View {
    let vocabulary: VocabularyData
    @ObservedObject var photos: CustomPhotoStore

    var body: some View {
        List {
            Section {
                ForEach(vocabulary.board.items) { item in
                    ButtonPhotoRow(buttonID: item.id,
                                   label: item.label,
                                   bundledSymbol: item.symbol,
                                   photos: photos)
                }
            } header: {
                Text("photos.homeSection")
            }

            ForEach(vocabulary.fringe.folders) { folder in
                Section {
                    ForEach(folder.words) { word in
                        ButtonPhotoRow(buttonID: word.id,
                                       label: word.label,
                                       bundledSymbol: word.symbol,
                                       photos: photos)
                    }
                } header: {
                    Text(verbatim: folder.label)
                }
            }
        }
        .navigationTitle(Text("photos.title"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ButtonPhotoRow: View {
    let buttonID: String
    let label: String
    let bundledSymbol: String?
    @ObservedObject var photos: CustomPhotoStore
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        HStack(spacing: 12) {
            thumbnail
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: label)
                    .font(.body.weight(.semibold))
                if photos.hasCustomPhoto(for: buttonID) {
                    Text("photos.customBadge")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if photos.hasCustomPhoto(for: buttonID) {
                Button("photos.reset", role: .destructive) {
                    try? photos.removePhoto(for: buttonID)
                }
                .buttonStyle(.bordered)
                .frame(minHeight: 44)
            }

            PhotosPicker(selection: $pickerItem, matching: .images) {
                Text("photos.choose")
                    .frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
        }
        .frame(minHeight: BoardMetrics.minTargetSize)
        .onChange(of: pickerItem) { _, newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self) {
                    try? photos.setPhoto(data, for: buttonID)
                }
                pickerItem = nil
            }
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
