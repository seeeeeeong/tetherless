import Foundation

@testable import TetherlessMenu

enum Resources {
    static let languages = ["en", "ko"]

    private static let directory = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../Resources")
        .standardizedFileURL

    static func strings(_ language: String) throws -> [String: String] {
        let file = directory.appending(path: "\(language).lproj/Localizable.strings")
        let content = try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil)
        return content as? [String: String] ?? [:]
    }

    static func wording(_ language: String) -> Wording {
        Wording(bundle: Bundle(url: directory.appending(path: "\(language).lproj")) ?? .main)
    }
}
