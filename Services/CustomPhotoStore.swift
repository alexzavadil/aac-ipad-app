import Combine
import Foundation
import UIKit

/// Local-only store for US-16 custom photo replacements keyed by button id.
///
/// Photos can replace the picture on any existing button (core or fringe, including feelings)
/// without changing the bundled vocabulary or moving any seat. Photos stay on the device
/// in Application Support and are never sent over the network.
///
/// Changing or removing photos in the UI is gated behind `EditLock.isUnlocked`.
@MainActor
final class CustomPhotoStore: ObservableObject {
    enum StoreError: Error, Equatable {
        case invalidButtonID
        case invalidImageData
    }

    /// Button ids that currently have a custom photo stored on this device.
    @Published private(set) var overriddenIDs: Set<String> = []

    let directory: URL
    private let fileManager: FileManager
    private var cache: [String: UIImage] = [:]

    static func defaultDirectory(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return base.appendingPathComponent("SCTalk", isDirectory: true)
            .appendingPathComponent("CustomPhotos", isDirectory: true)
    }

    // A nil directory means the default Application Support location (resolved in the body,
    // since default arguments are evaluated in the caller's context).
    init(directory: URL? = nil,
         fileManager: FileManager = .default) {
        self.directory = directory ?? CustomPhotoStore.defaultDirectory(fileManager: fileManager)
        self.fileManager = fileManager
        try? fileManager.createDirectory(at: self.directory, withIntermediateDirectories: true)
        reloadIndex()
    }

    func hasCustomPhoto(for buttonID: String) -> Bool {
        overriddenIDs.contains(buttonID)
    }

    func image(for buttonID: String) -> UIImage? {
        guard overriddenIDs.contains(buttonID) else { return nil }
        if let cached = cache[buttonID] { return cached }
        guard let url = fileURL(for: buttonID),
              let data = try? Data(contentsOf: url),
              let image = UIImage(data: data) else {
            return nil
        }
        cache[buttonID] = image
        return image
    }

    /// Saves a local photo override for `buttonID`. Replaces any previous override for that button.
    func setPhoto(_ data: Data, for buttonID: String) throws {
        guard let url = fileURL(for: buttonID) else { throw StoreError.invalidButtonID }
        guard let image = UIImage(data: data) else { throw StoreError.invalidImageData }
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        // Store a JPEG copy on device (falls back to raw data if JPEG encoding fails).
        let payload = image.jpegData(compressionQuality: 0.85) ?? data
        try payload.write(to: url, options: .atomic)
        cache[buttonID] = image
        overriddenIDs.insert(buttonID)
    }

    /// Removes the custom photo for `buttonID`, reverting the button to its bundled symbol or text.
    func removePhoto(for buttonID: String) throws {
        guard let url = fileURL(for: buttonID) else { throw StoreError.invalidButtonID }
        if fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
        cache.removeValue(forKey: buttonID)
        overriddenIDs.remove(buttonID)
    }

    /// Returns raw stored JPEG data for every custom photo (used by US-17 Files backup).
    func allPhotoData() -> [String: Data] {
        var result: [String: Data] = [:]
        for id in overriddenIDs {
            if let url = fileURL(for: id), let data = try? Data(contentsOf: url) {
                result[id] = data
            }
        }
        return result
    }

    /// Replaces all stored custom photos with the supplied dictionary (used by US-17 Files restore).
    func replaceAll(with photos: [String: Data]) throws {
        for id in Array(overriddenIDs) where photos[id] == nil {
            try removePhoto(for: id)
        }
        for (id, data) in photos {
            try setPhoto(data, for: id)
        }
    }

        private func reloadIndex() {
        guard let entries = try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil) else {
            overriddenIDs = []
            return
        }
        var found = Set<String>()
        for url in entries where url.pathExtension.lowercased() == "jpg" {
            let id = url.deletingPathExtension().lastPathComponent
            if !id.isEmpty { found.insert(id) }
        }
        overriddenIDs = found
    }

    private func fileURL(for buttonID: String) -> URL? {
        let trimmed = buttonID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !trimmed.contains("/"),
              !trimmed.contains("\\"),
              !trimmed.contains("..") else {
            return nil
        }
        return directory.appendingPathComponent("\(trimmed).jpg", isDirectory: false)
    }
}
