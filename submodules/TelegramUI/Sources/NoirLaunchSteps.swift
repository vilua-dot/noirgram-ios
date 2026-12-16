import Foundation
import UIKit

private var launchSteps: [String] = []
private var launchIsFinished = false
private var launchStepsLabel: UILabel?

/// Logs how far the launch has got. The steps are shown on screen when no interface appears.
func noirLaunchStep(_ text: String) {
    NSLog("[SG.Launch] %@", text)
    DispatchQueue.main.async {
        launchSteps.append(text)
    }
}

/// The main screen or the login screen is there.
func noirLaunchFinished() {
    launchIsFinished = true
    launchStepsLabel?.removeFromSuperview()
    launchStepsLabel = nil
}

func noirShowLaunchSteps(window: UIWindow?) {
    DispatchQueue.main.async {
        guard let window = window, !launchIsFinished, launchStepsLabel == nil else {
            return
        }
        let label = UILabel()
        launchStepsLabel = label
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 13.0)
        label.textColor = .white
        label.backgroundColor = .black
        label.text = "NoirGram could not start. Please send a screenshot of this screen.\n\n" + launchSteps.joined(separator: "\n")
        label.frame = window.bounds
        label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        label.layer.zPosition = 10000.0
        window.addSubview(label)
        window.makeKeyAndVisible()
    }
}
