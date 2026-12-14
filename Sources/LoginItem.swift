// Open at login via a per-user LaunchAgent (restarts after a crash, not after Quit).
// Turning it off only removes the plist: the running copy keeps running until you quit it.
import Foundation

enum LoginItem {
    static let label = "com.nc9.jackfield"
    static var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    static var isEnabled: Bool { FileManager.default.fileExists(atPath: plistURL.path) }

    static func set(_ on: Bool) {
        if !on {
            try? FileManager.default.removeItem(at: plistURL)
            log("login item off")
            return
        }
        var exe = Bundle.main.executableURL?.path ?? CommandLine.arguments[0]
        // Homebrew: point at the stable opt link, not the versioned Cellar path an upgrade deletes.
        if let r = exe.range(of: #"/Cellar/jackfield/[^/]+/"#, options: .regularExpression) {
            exe.replaceSubrange(r, with: "/opt/jackfield/")
        }
        let logPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/jackfield.log").path
        let plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": [exe],
            "RunAtLoad": true,
            "KeepAlive": ["SuccessfulExit": false],
            "ProcessType": "Interactive",
            "StandardOutPath": logPath,
            "StandardErrorPath": logPath,
        ]
        do {
            try FileManager.default.createDirectory(at: plistURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try data.write(to: plistURL)
            log("login item on")
        } catch {
            log("login item failed: \(error)")
        }
    }
}
