import SwiftUI
import TetherlessCore

struct RouteView: View {
    nonisolated static let radius: CGFloat = 19

    let route: Route
    let wording: Wording

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            StopView(symbol: "laptopcomputer", name: wording["stop.mac"], stop: route.mac)
            StopView(symbol: "smartphone", name: wording["stop.phone"], stop: route.phone)
            StopView(symbol: "globe", name: wording["stop.internet"], stop: route.internet)
        }
        .background(alignment: .top) {
            LinkView(from: route.mac, to: route.phone, position: 0)
            LinkView(from: route.phone, to: route.internet, position: 1)
        }
        .animation(.easeOut(duration: 0.25), value: route)
        .accessibilityHidden(true)
    }
}

private struct StopView: View {
    let symbol: String
    let name: String
    let stop: Route.Stop

    private var color: Color {
        Palette.color(of: stop)
    }

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(color)
                .frame(width: RouteView.radius * 2, height: RouteView.radius * 2)
                .background { ring }
                .overlay(alignment: .topTrailing) { badge }
            Text(name)
                .font(.caption)
                .foregroundStyle(stop == .waiting ? .secondary : .primary)
        }
        .frame(maxWidth: .infinity)
    }

    private var ring: some View {
        Circle()
            .fill(stop == .waiting ? .clear : color.opacity(0.16))
            .strokeBorder(color.opacity(stop == .waiting ? 0.35 : 0), lineWidth: 1.5)
    }

    @ViewBuilder private var badge: some View {
        if stop == .problem {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 14, weight: .semibold))
                .symbolRenderingMode(.palette)
                .foregroundStyle(.background, color)
                .offset(x: 4, y: -3)
        }
    }
}

private struct LinkView: View {
    let from: Route.Stop
    let to: Route.Stop
    let position: Int

    private var isConnected: Bool {
        from == .reached && to == .reached
    }

    var body: some View {
        LinkShape(position: position)
            .stroke(
                isConnected ? Palette.connected : Color.secondary.opacity(0.45),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: isConnected ? [] : [0.5, 5])
            )
            .frame(height: RouteView.radius * 2)
    }
}

private struct LinkShape: Shape {
    let position: Int

    func path(in rect: CGRect) -> Path {
        let column = rect.width / 3
        let gap = RouteView.radius + 6
        let start = column * (CGFloat(position) + 0.5) + gap
        let end = column * (CGFloat(position) + 1.5) - gap
        return Path { path in
            path.move(to: CGPoint(x: start, y: rect.midY))
            path.addLine(to: CGPoint(x: end, y: rect.midY))
        }
    }
}
