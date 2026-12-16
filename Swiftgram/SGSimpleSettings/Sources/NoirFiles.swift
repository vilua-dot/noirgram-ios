import Foundation

/// Files the user picked for NoirGram: the custom font and the chat background video.
public enum NoirFiles {
    public static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let url = base.appendingPathComponent("NoirGram", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    public static var font: URL {
        return self.directory.appendingPathComponent("font", isDirectory: false)
    }

    public static var backgroundVideo: URL {
        return self.directory.appendingPathComponent("background.mp4", isDirectory: false)
    }
}

/// NoirGram's own strings: Russian, and English for every other language.
public func noirText(_ languageCode: String, ru: String, en: String) -> String {
    return languageCode.hasPrefix("ru") ? ru : en
}
