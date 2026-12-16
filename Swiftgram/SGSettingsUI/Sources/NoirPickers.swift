import Foundation
import UIKit
import AVFoundation
import PhotosUI
import UniformTypeIdentifiers
import Display
import SGSimpleSettings

private func replaceFile(at destination: URL, with source: URL) -> Bool {
    let manager = FileManager.default
    do {
        if manager.fileExists(atPath: destination.path) {
            try manager.removeItem(at: destination)
        }
        try manager.copyItem(at: source, to: destination)
        return true
    } catch {
        return false
    }
}

/// Copies a .ttf/.otf file into the app.
final class NoirFontPicker: NSObject, UIDocumentPickerDelegate {
    private let completion: (Bool) -> Void

    init(completion: @escaping (Bool) -> Void) {
        self.completion = completion
    }

    func present(from controller: UIViewController) {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.font], asCopy: true)
        picker.delegate = self
        controller.present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else {
            return
        }
        self.completion(NoirFont.familyName(url: url) != nil && replaceFile(at: NoirFiles.font, with: url))
    }
}

/// Imports a video from the photo library without its sound, so that playing it never interrupts music.
final class NoirVideoPicker: NSObject, PHPickerViewControllerDelegate {
    private let started: () -> Void
    private let completion: (Bool) -> Void

    init(started: @escaping () -> Void, completion: @escaping (Bool) -> Void) {
        self.started = started
        self.completion = completion
    }

    func present(from controller: UIViewController) {
        var configuration = PHPickerConfiguration()
        configuration.filter = .videos
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        controller.present(picker, animated: true)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider else {
            return
        }
        self.started()
        let completion = self.completion
        let finish: (Bool) -> Void = { success in
            DispatchQueue.main.async {
                completion(success)
            }
        }
        let _ = provider.loadFileRepresentation(forTypeIdentifier: UTType.movie.identifier, completionHandler: { url, _ in
            // The file disappears when this handler returns.
            let copy = FileManager.default.temporaryDirectory.appendingPathComponent("noir-source-\(UUID().uuidString).mov")
            guard let url = url, replaceFile(at: copy, with: url) else {
                finish(false)
                return
            }
            NoirVideoPicker.export(source: copy, completion: { success in
                try? FileManager.default.removeItem(at: copy)
                finish(success)
            })
        })
    }

    private static func export(source: URL, completion: @escaping (Bool) -> Void) {
        let asset = AVURLAsset(url: source)
        let composition = AVMutableComposition()
        guard let track = asset.tracks(withMediaType: .video).first, let target = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid) else {
            completion(false)
            return
        }
        // Longer videos only take up space: the background is a loop.
        let duration = CMTimeMinimum(track.timeRange.duration, CMTime(seconds: 60.0, preferredTimescale: 600))
        do {
            try target.insertTimeRange(CMTimeRange(start: track.timeRange.start, duration: duration), of: track, at: .zero)
        } catch {
            completion(false)
            return
        }
        target.preferredTransform = track.preferredTransform
        guard let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPreset1920x1080) else {
            completion(false)
            return
        }
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("noir-export-\(UUID().uuidString).mp4")
        session.outputURL = output
        session.outputFileType = .mp4
        session.exportAsynchronously(completionHandler: {
            let success = session.status == .completed && replaceFile(at: NoirFiles.backgroundVideo, with: output)
            try? FileManager.default.removeItem(at: output)
            completion(success)
        })
    }
}
