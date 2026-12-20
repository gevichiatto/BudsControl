import Foundation

/// Starts the app at login through a per-user LaunchAgent.
///
/// `SMAppService` would be the modern API, but it requires a properly signed app;
/// a LaunchAgent works with the ad-hoc signature this project builds with.
/// Changes take effect at the next login: the running instance is left alone.
enum LoginItem {
    static let label = "io.github.gevichiatto.BudsControl"

    static var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    static var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            guard let executable = Bundle.main.executablePath else { return }
            let plist: [String: Any] = [
                "Label": label,
                "ProgramArguments": [executable],
                "RunAtLoad": true,
                // Restart after a crash, but not after the user chooses Quit.
                "KeepAlive": ["SuccessfulExit": false],
                "ProcessType": "Interactive",
            ]
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try FileManager.default.createDirectory(
                at: plistURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: plistURL, options: .atomic)
        } else if isEnabled {
            try FileManager.default.removeItem(at: plistURL)
        }
    }
}
