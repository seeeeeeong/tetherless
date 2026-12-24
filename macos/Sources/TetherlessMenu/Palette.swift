import AppKit
import SwiftUI
import TetherlessCore

enum Palette {
    static let connected = adaptive(light: 0x147A56, dark: 0x34C38F)
    static let problem = adaptive(light: 0xA85B00, dark: 0xF0B44C)

    static func color(of stop: Route.Stop) -> Color {
        switch stop {
        case .reached: connected
        case .problem: problem
        case .waiting: .secondary
        }
    }

    private static func adaptive(light: Int, dark: Int) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                return color(isDark ? dark : light)
            })
    }

    private static func color(_ hex: Int) -> NSColor {
        let component = { (shift: Int) in CGFloat((hex >> shift) & 0xFF) / 255 }
        return NSColor(srgbRed: component(16), green: component(8), blue: component(0), alpha: 1)
    }
}
