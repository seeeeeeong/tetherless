import AppKit
import SwiftUI

struct FooterView: View {
    private static let help = URL(string: "https://github.com/seeeeeeong/tetherless#no-internet")!

    let wording: Wording
    let version: String

    var body: some View {
        HStack(spacing: 14) {
            Link(wording["help"], destination: Self.help)
            Button(wording["hide"]) { NSApplication.shared.terminate(nil) }
                .help(wording["hide.explanation"])
            Spacer()
            Text(verbatim: version).foregroundStyle(.tertiary)
        }
        .buttonStyle(.plain)
        .font(.callout)
        .foregroundStyle(.secondary)
    }
}
