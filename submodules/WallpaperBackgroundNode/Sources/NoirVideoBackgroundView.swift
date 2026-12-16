import Foundation
import UIKit
import AVFoundation
import SGSimpleSettings

/// The user's looping video behind the chat. It plays only on screen, in a foreground app, outside Low Power Mode.
final class NoirVideoBackgroundView: UIView {
    override static var layerClass: AnyClass {
        return AVPlayerLayer.self
    }

    private let player: AVQueuePlayer
    private let looper: AVPlayerLooper
    private var observers: [NSObjectProtocol] = []
    private var isForeground = true

    static func makeIfEnabled() -> NoirVideoBackgroundView? {
        let url = NoirFiles.backgroundVideo
        guard SGSimpleSettings.shared.noirBackgroundVideo, FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }
        return NoirVideoBackgroundView(url: url)
    }

    private init(url: URL) {
        self.player = AVQueuePlayer()
        self.looper = AVPlayerLooper(player: self.player, templateItem: AVPlayerItem(url: url))

        super.init(frame: CGRect())

        self.player.isMuted = true
        self.player.preventsDisplaySleepDuringVideoPlayback = false
        self.isUserInteractionEnabled = false
        self.clipsToBounds = true
        self.backgroundColor = .black
        if let layer = self.layer as? AVPlayerLayer {
            layer.videoGravity = .resizeAspectFill
            layer.player = self.player
        }

        let center = NotificationCenter.default
        self.observers.append(center.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main, using: { [weak self] _ in
            self?.isForeground = false
            self?.updatePlayback()
        }))
        self.observers.append(center.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main, using: { [weak self] _ in
            self?.isForeground = true
            self?.updatePlayback()
        }))
        self.observers.append(center.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main, using: { [weak self] _ in
            self?.updatePlayback()
        }))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        for observer in self.observers {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        self.updatePlayback()
    }

    private func updatePlayback() {
        if self.window != nil && self.isForeground && !ProcessInfo.processInfo.isLowPowerModeEnabled {
            self.player.play()
        } else {
            self.player.pause()
        }
    }
}
