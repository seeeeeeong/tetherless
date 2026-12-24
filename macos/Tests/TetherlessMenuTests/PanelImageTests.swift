import AppKit
import SwiftUI
import Testing
import TetherlessCore

@testable import TetherlessMenu

@MainActor
struct PanelImageTests {
    private static let output = ProcessInfo.processInfo.environment["PANEL_IMAGES"].map { URL(filePath: $0) }

    @Test(arguments: Message.allCases, Resources.languages)
    func fitsEveryMessage(message: Message, language: String) async throws {
        let model = try await model(showing: message)
        #expect(model.message == message)
        for appearance in [NSAppearance.Name.aqua, .darkAqua] {
            let panel = PanelView(model: model, wording: Resources.wording(language), version: "1.0.0")
            let image = try #require(render(panel, appearance: appearance))
            #expect(image.size.width == 300)
            try save(image, as: "\(message.rawValue)-\(language)-\(appearance == .aqua ? "light" : "dark")")
        }
    }

    @Test(arguments: StatusGlyph.Status.allCases)
    func fitsTheMenuBar(status: StatusGlyph.Status) throws {
        let icon = Image(nsImage: StatusGlyph.image(for: status)).foregroundStyle(.primary).padding(4)
        let image = try #require(render(icon, appearance: .aqua))
        #expect(image.size.height <= 26)
        try save(image, as: "icon-\(status)")
    }

    private func model(showing message: Message) async throws -> PanelModel {
        let connection = try #require(
            Connection.allCases.first { Message(connection: $0, hasInternet: message != .noInternet) == message })
        let service = try FakeService(state: connection.rawValue)
        try service.service.setPaused(connection == .paused)
        let model = PanelModel(service: service.service, reachesInternet: { message != .noInternet })
        await model.checkInternet()
        return model
    }

    private func render(_ view: some View, appearance: NSAppearance.Name) -> NSBitmapImageRep? {
        let host = NSHostingView(rootView: view.background(Color(nsColor: .windowBackgroundColor)))
        let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance)
        window.contentView = host
        window.setContentSize(host.fittingSize)
        host.layoutSubtreeIfNeeded()
        guard let image = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: image)
        return image
    }

    private func save(_ image: NSBitmapImageRep, as name: String) throws {
        guard let output = Self.output else { return }
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        try image.representation(using: .png, properties: [:])?.write(to: output.appending(path: "\(name).png"))
    }
}
