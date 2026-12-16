import Foundation

private struct NoirContainer {
    let url: URL
    let isAppGroup: Bool
}

/// A sideloaded app may be signed without its app group. Nothing but the app itself needs the shared folder then,
/// so the data goes to the app's own folder, and stays there if a later signature does include the group.
private let noirContainer: NoirContainer? = {
    let manager = FileManager.default
    let group = manager.containerURL(forSecurityApplicationGroupIdentifier: sgAppGroupIdentifier())
    if Bundle.main.bundlePath.hasSuffix(".appex") {
        return group.map { NoirContainer(url: $0, isAppGroup: true) }
    }
    let own = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("NoirGramData", isDirectory: true)
    func hasData(_ url: URL) -> Bool {
        return manager.fileExists(atPath: url.appendingPathComponent("telegram-data").path)
    }
    if let group = group, hasData(group) || !hasData(own) {
        return NoirContainer(url: group, isAppGroup: true)
    }
    do {
        try manager.createDirectory(at: own, withIntermediateDirectories: true)
    } catch {
        return nil
    }
    return NoirContainer(url: own, isAppGroup: false)
}()

/// The folder with all account data: the app group container, or the app's own folder without an app group.
public func noirDataContainerURL() -> URL? {
    return noirContainer?.url
}

/// False when the app runs without its app group, so nothing may refer to the group.
public func noirUsesAppGroup() -> Bool {
    return noirContainer?.isAppGroup ?? false
}
