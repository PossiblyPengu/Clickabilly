import Photos
import SwiftUI

/// Keeps new photos until the player's camera is closed, and then gives them to the Photos app.
@MainActor
final class Album {
    static let shared = Album()
    /// The photos themselves, and small copies of them for the player's display.
    private let waiting = URL.applicationSupportDirectory.appending(path: "New photos"), shown = URL.cachesDirectory.appending(path: "Shown photos")
    private var isBusy = false

    private init() {
        try? FileManager.default.removeItem(at: shown)
        for folder in [waiting, shown] { try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
    }

    func keep(_ file: Data, small: CGImage) -> Lens.Photo? {
        let name = UUID().uuidString + ".jpg", copy = shown.appending(path: name), image = UIImage(cgImage: small)
        guard (try? file.write(to: waiting.appending(path: name), options: .atomic)) != nil else { return nil }
        try? image.jpegData(compressionQuality: 0.9)?.write(to: copy)
        Artwork.shared.keep(image, for: copy)
        return Lens.Photo(copy, isUpright: small.height > small.width)
    }

    /// Throws a photo away, unless the Photos app already has it.
    func drop(_ photo: Lens.Photo) {
        for folder in [waiting, shown] { try? FileManager.default.removeItem(at: folder.appending(path: photo.url.lastPathComponent)) }
    }

    /// Asks once whether photos may go to the Photos app.
    func ask() async {
        if PHPhotoLibrary.authorizationStatus(for: .addOnly) == .notDetermined { _ = await PHPhotoLibrary.requestAuthorization(for: .addOnly) }
    }

    /// Gives every photo that is waiting to the Photos app. Returns what to tell about it, if there is anything to tell.
    @discardableResult
    func handOver() async -> String? {
        let files = (try? FileManager.default.contentsOfDirectory(at: waiting, includingPropertiesForKeys: [.creationDateKey])) ?? []
        guard !isBusy, !files.isEmpty else { return nil }
        let count = files.count == 1 ? "Your photo" : "Your \(files.count) photos"
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        guard status == .authorized || status == .limited else { return "\(count) can't be kept until you let Clickabilly add to Photos in Settings." }
        isBusy = true
        defer { isBusy = false }
        // Leaving the app mustn't cut this short.
        let more = UIApplication.shared.beginBackgroundTask()
        defer { UIApplication.shared.endBackgroundTask(more) }
        var saved = 0
        for file in files.sorted(by: { Self.date($0) < Self.date($1) }) {
            guard await Self.save(file, taken: Self.date(file)) else { continue }
            try? FileManager.default.removeItem(at: file)
            saved += 1
        }
        return saved == files.count ? "\(count) \(saved == 1 ? "is" : "are") in the Photos app" : "Some photos couldn't be saved. Clickabilly will try again."
    }

    private static func date(_ file: URL) -> Date { (try? file.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast }

    private nonisolated static func save(_ file: URL, taken: Date) async -> Bool {
        do {
            try await PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.creationDate = taken
                request.addResource(with: .photo, fileURL: file, options: nil)
            }
            return true
        } catch { return false }
    }
}
