import SwiftUI
import TetherlessCore

struct PanelView: View {
    let model: PanelModel
    let wording: Wording
    let version: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            explanation
            RouteView(route: model.route, wording: wording)
            if let traffic = model.traffic {
                Text(wording.traffic(traffic))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            Divider()
            FooterView(wording: wording, version: version)
        }
        .padding(16)
        .frame(width: 300)
        .task(id: model.connection) { await followInternet() }
        .task { await followTraffic() }
        .onDisappear { model.forgetInternet() }
    }

    private var header: some View {
        HStack {
            Text(verbatim: "Tetherless").font(.headline)
            Spacer()
            Toggle(
                wording["automatic"],
                isOn: Binding(get: { model.isAutomatic }, set: { model.setAutomatic($0) })
            )
            .toggleStyle(.switch)
            .labelsHidden()
            .tint(Palette.connected)
            .disabled(!model.canBeSwitched)
        }
    }

    private var explanation: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(wording.title(model.message)).font(.title3.weight(.semibold))
            Text(wording.detail(model.message)).foregroundStyle(.secondary)
            if let command = model.message.command {
                CommandView(command: command, wording: wording).padding(.top, 6)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
    }

    private func followInternet() async {
        while !Task.isCancelled {
            await model.checkInternet()
            try? await Task.sleep(for: .seconds(10))
        }
    }

    private func followTraffic() async {
        while !Task.isCancelled {
            model.measureTraffic()
            try? await Task.sleep(for: .seconds(1))
        }
    }
}
