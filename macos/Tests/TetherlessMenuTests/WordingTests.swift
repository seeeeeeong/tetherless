import Testing
import TetherlessCore

@testable import TetherlessMenu

struct WordingTests {
    private let wording = Resources.wording

    @Test(arguments: Message.allCases)
    func explainsEveryMessage(message: Message) {
        #expect(!wording.title(message).hasSuffix(".title"))
        #expect(!wording.detail(message).hasSuffix(".detail"))
    }

    @Test(arguments: ["automatic", "copy", "copied", "help", "star", "hide", "hide.explanation"])
    func namesEveryControl(key: String) {
        #expect(wording[key] != key)
    }

    @Test func showsSizesInEnglishOnEveryMac() {
        let text = wording.traffic(Traffic(received: 320_000_000, sent: 0))
        #expect(text == "320 MB down, 0 bytes up since it turned on")
    }
}
