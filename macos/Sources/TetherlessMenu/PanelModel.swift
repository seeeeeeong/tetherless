import Foundation
import Observation
import TetherlessCore

@MainActor
@Observable
public final class PanelModel {
    private(set) var connection: Connection
    private var isPaused: Bool
    private(set) var hasInternet: Bool?
    private(set) var traffic: Traffic?

    private let service: Service
    private let reachesInternet: @Sendable () async -> Bool

    var message: Message {
        Message(connection: connection, hasInternet: hasInternet)
    }

    var route: Route {
        Route(connection: connection, hasInternet: hasInternet)
    }

    var isAutomatic: Bool {
        connection != .missing && !isPaused
    }

    var canBeSwitched: Bool {
        connection != .missing && service.canBePaused
    }

    init(service: Service, reachesInternet: @escaping @Sendable () async -> Bool = InternetProbe.succeeds) {
        self.service = service
        self.reachesInternet = reachesInternet
        connection = service.connection()
        isPaused = service.isPaused
    }

    func refresh() {
        isPaused = service.isPaused
        let current = service.connection()
        guard current != connection else { return }
        connection = current
        hasInternet = nil
        traffic = nil
    }

    func setAutomatic(_ automatic: Bool) {
        try? service.setPaused(!automatic)
        refresh()
    }

    func measureTraffic() {
        traffic = connection == .on ? Traffic.through(interfaceWithAddress: Traffic.tunnelAddress) : nil
    }

    func checkInternet() async {
        guard connection == .on else { return }
        let reached = await reachesInternet()
        guard connection == .on, !Task.isCancelled else { return }
        hasInternet = reached
    }

    func forgetInternet() {
        hasInternet = nil
    }
}
