import AppKit
import TetherlessCore

enum StatusGlyph {
    enum Status: CaseIterable {
        case connected
        case problem
        case idle

        init(route: Route) {
            if route.stops.contains(.problem) {
                self = .problem
            } else {
                self = route.stops.allSatisfy { $0 == .reached } ? .connected : .idle
            }
        }
    }

    private static let size = NSSize(width: 18, height: 18)
    private static let viewport: CGFloat = 24
    private static let center = NSPoint(x: 12, y: 11)

    static func image(for status: Status) -> NSImage {
        let image = NSImage(size: size, flipped: false) { rect in
            let transform = NSAffineTransform()
            transform.scale(by: rect.width / viewport)
            transform.concat()
            draw(status)
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func draw(_ status: Status) {
        NSColor.black.withAlphaComponent(status == .idle ? 0.45 : 1).set()
        arc(radius: 7.75, width: 2.5).stroke()
        arc(radius: 2.9, width: 2.2).stroke()
        NSBezierPath(rect: NSRect(x: 10.6, y: 3, width: 2.8, height: 6.5)).fill()
        if status == .problem {
            drawWarning()
        }
    }

    private static func arc(radius: CGFloat, width: CGFloat) -> NSBezierPath {
        let path = NSBezierPath()
        path.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 180)
        path.lineWidth = width
        return path
    }

    private static func drawWarning() {
        let bar = NSBezierPath(
            roundedRect: NSRect(x: 18.6, y: 5.2, width: 2.6, height: 6.6), xRadius: 1.3, yRadius: 1.3)
        let dot = NSBezierPath(ovalIn: NSRect(x: 18.5, y: 1.2, width: 2.8, height: 2.8))
        clear(around: NSRect(x: 16.6, y: 0, width: 7.4, height: 13.6))
        bar.fill()
        dot.fill()
    }

    private static func clear(around rect: NSRect) {
        NSGraphicsContext.current?.saveGraphicsState()
        NSGraphicsContext.current?.compositingOperation = .clear
        NSBezierPath(roundedRect: rect, xRadius: 3, yRadius: 3).fill()
        NSGraphicsContext.current?.restoreGraphicsState()
    }
}
