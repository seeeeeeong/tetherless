import Testing

@testable import TetherlessCore

struct RouteTests {
    @Test func reachesTheInternetWhenOn() {
        #expect(Route(connection: .on, hasInternet: nil).stops == [.reached, .reached, .reached])
        #expect(Route(connection: .on, hasInternet: true).stops == [.reached, .reached, .reached])
    }

    @Test func stopsAtTheInternetWhenThePhoneHasNone() {
        #expect(Route(connection: .on, hasInternet: false).stops == [.reached, .reached, .problem])
    }

    @Test(arguments: [Connection.blocked, .appClosed, .otherPhone])
    func stopsAtThePhone(connection: Connection) {
        #expect(Route(connection: connection, hasInternet: nil).stops == [.reached, .problem, .waiting])
    }

    @Test(arguments: [Connection.noWifi, .otherNetwork])
    func waitsForThePhone(connection: Connection) {
        #expect(Route(connection: connection, hasInternet: nil).stops == [.reached, .waiting, .waiting])
    }

    @Test(arguments: [Connection.otherTunnel, .missing])
    func stopsAtTheMac(connection: Connection) {
        #expect(Route(connection: connection, hasInternet: nil).stops == [.problem, .waiting, .waiting])
    }

    @Test func isIdleWhenPaused() {
        #expect(Route(connection: .paused, hasInternet: nil).stops == [.waiting, .waiting, .waiting])
    }

    @Test(arguments: Connection.allCases)
    func onlyKnowsAboutTheInternetWhenOn(connection: Connection) {
        guard connection != .on else { return }
        #expect(Route(connection: connection, hasInternet: false) == Route(connection: connection, hasInternet: true))
    }
}
