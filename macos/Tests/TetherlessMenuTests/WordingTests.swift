import Testing
import TetherlessCore

@testable import TetherlessMenu

struct WordingTests {
    @Test(arguments: Message.allCases, Resources.languages)
    func explainsEveryMessage(message: Message, language: String) {
        let wording = Resources.wording(language)
        #expect(!wording.title(message).hasSuffix(".title"))
        #expect(!wording.detail(message).hasSuffix(".detail"))
    }

    @Test func translatesTheSameTexts() throws {
        #expect(try Set(Resources.strings("en").keys) == Set(Resources.strings("ko").keys))
    }

    @Test func showsHowMuchWentThrough() {
        let text = Resources.wording("en").traffic(Traffic(received: 320_000_000, sent: 0))
        #expect(text.contains("320"))
        #expect(text.contains("down"))
    }
}
