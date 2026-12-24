import Foundation

public struct Service: Sendable {
    private static let directory = "/Library/Application Support/tetherless"

    public static var installed: Service {
        Service(directory: URL(filePath: UserDefaults.standard.string(forKey: "service") ?? directory))
    }

    private let state: URL
    private let control: URL
    private let pause: URL

    public init(directory: URL) {
        state = directory.appending(path: "run/state")
        control = directory.appending(path: "control")
        pause = control.appending(path: "paused")
    }

    public var isPaused: Bool {
        FileManager.default.fileExists(atPath: pause.path)
    }

    public var canBePaused: Bool {
        FileManager.default.isWritableFile(atPath: control.path)
    }

    public func connection() -> Connection {
        guard let report = try? String(contentsOf: state, encoding: .utf8) else { return .missing }
        return Connection(rawValue: report.trimmingCharacters(in: .whitespacesAndNewlines)) ?? .missing
    }

    public func setPaused(_ paused: Bool) throws {
        guard paused != isPaused else { return }
        if paused {
            try Data().write(to: pause)
        } else {
            try FileManager.default.removeItem(at: pause)
        }
    }
}
