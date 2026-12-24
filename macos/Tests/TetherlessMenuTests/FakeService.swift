import Foundation
import TetherlessCore

struct FakeService {
    let service: Service
    private let directory: URL

    init(state: String) throws {
        directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        for name in ["run", "control"] {
            try FileManager.default.createDirectory(
                at: directory.appending(path: name), withIntermediateDirectories: true)
        }
        service = Service(directory: directory)
        try report(state)
    }

    func report(_ state: String) throws {
        try Data(state.utf8).write(to: directory.appending(path: "run/state"))
    }
}
