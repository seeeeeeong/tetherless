import Foundation

@testable import TetherlessMenu

enum Resources {
    private static let texts = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../Resources/en.lproj")
        .standardizedFileURL

    static var wording: Wording {
        Wording(bundle: Bundle(url: texts) ?? .main)
    }
}
