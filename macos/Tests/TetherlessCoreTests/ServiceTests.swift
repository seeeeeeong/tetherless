import Foundation
import Testing

@testable import TetherlessCore

struct ServiceTests {
    private let directory: URL
    private let service: Service

    init() throws {
        directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        for name in ["run", "control"] {
            try FileManager.default.createDirectory(
                at: directory.appending(path: name), withIntermediateDirectories: true)
        }
        service = Service(directory: directory)
    }

    private func report(_ state: String) throws {
        try Data("\(state)\n".utf8).write(to: directory.appending(path: "run/state"))
    }

    @Test(arguments: [
        ("on", Connection.on),
        ("blocked", .blocked),
        ("paused", .paused),
        ("no-wifi", .noWifi),
        ("other-network", .otherNetwork),
        ("app-closed", .appClosed),
        ("other-phone", .otherPhone),
        ("other-tunnel", .otherTunnel),
    ])
    func readsWhatTheServiceReports(state: String, expected: Connection) throws {
        try report(state)
        #expect(service.connection() == expected)
    }

    @Test func isMissingWithoutAReport() {
        #expect(service.connection() == .missing)
    }

    @Test func isMissingWhenTheReportIsUnknown() throws {
        try report("something new")
        #expect(service.connection() == .missing)
    }

    @Test func pausesAndResumes() throws {
        #expect(!service.isPaused)
        try service.setPaused(true)
        #expect(service.isPaused)
        #expect(FileManager.default.fileExists(atPath: directory.appending(path: "control/paused").path))
        try service.setPaused(true)
        try service.setPaused(false)
        try service.setPaused(false)
        #expect(!service.isPaused)
    }

    @Test func canOnlyBePausedByTheOwner() throws {
        #expect(service.canBePaused)
        #expect(!Service(directory: directory.appending(path: "nothing")).canBePaused)
    }
}
