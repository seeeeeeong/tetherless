import SwiftUI
import TetherlessCore

public struct MenuBarApp: App {
    private static let interval = Duration.seconds(2)

    @State private var model: PanelModel
    private let wording = Wording()

    public init() {
        let model = PanelModel(service: .installed)
        _model = State(initialValue: model)
        Task { await Self.follow(model) }
    }

    public var body: some Scene {
        MenuBarExtra {
            PanelView(model: model, wording: wording, version: version)
        } label: {
            Image(nsImage: StatusGlyph.image(for: StatusGlyph.Status(route: model.route)))
                .accessibilityLabel("Tetherless: \(wording.title(model.message))")
        }
        .menuBarExtraStyle(.window)
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    private static func follow(_ model: PanelModel) async {
        while !Task.isCancelled {
            model.refresh()
            try? await Task.sleep(for: interval, tolerance: .seconds(1))
        }
    }
}
