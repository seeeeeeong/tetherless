import Foundation
import TetherlessCore

public struct Wording {
    private static let english = Locale(identifier: "en_US")

    private let bundle: Bundle

    public init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    subscript(key: String) -> String {
        bundle.localizedString(forKey: key, value: nil, table: nil)
    }

    func title(_ message: Message) -> String {
        self["\(message.rawValue).title"]
    }

    func detail(_ message: Message) -> String {
        self["\(message.rawValue).detail"]
    }

    func traffic(_ traffic: Traffic) -> String {
        String(format: self["traffic"], size(traffic.received), size(traffic.sent))
    }

    private func size(_ bytes: UInt64) -> String {
        Int64(clamping: bytes).formatted(.byteCount(style: .decimal, spellsOutZero: false).locale(Self.english))
    }
}
