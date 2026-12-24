import AppKit
import SwiftUI

struct CommandView: View {
    let command: String
    let wording: Wording
    @State private var isCopied = false

    var body: some View {
        HStack {
            Text(verbatim: command)
                .font(.callout.monospaced())
                .textSelection(.enabled)
            Spacer()
            Button(wording[isCopied ? "copied" : "copy"], action: copy)
                .controlSize(.small)
        }
        .padding(.leading, 10)
        .padding([.vertical, .trailing], 6)
        .background(.quaternary.opacity(0.6), in: .rect(cornerRadius: 7))
    }

    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(command, forType: .string)
        isCopied = true
    }
}
