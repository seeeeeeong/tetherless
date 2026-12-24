import AppKit
import Testing
import TetherlessCore

@testable import TetherlessMenu

struct StatusGlyphTests {
    @Test(arguments: [
        (Connection.on, StatusGlyph.Status.connected),
        (.blocked, .problem),
        (.appClosed, .problem),
        (.missing, .problem),
        (.otherNetwork, .idle),
        (.paused, .idle),
    ])
    func followsTheRoute(connection: Connection, expected: StatusGlyph.Status) {
        #expect(StatusGlyph.Status(route: Route(connection: connection, hasInternet: nil)) == expected)
    }

    @Test func looksDifferentForEveryStatus() {
        let images = StatusGlyph.Status.allCases.map { StatusGlyph.image(for: $0).tiffRepresentation }
        #expect(Set(images).count == StatusGlyph.Status.allCases.count)
    }
}
