public struct Route: Equatable, Sendable {
    public enum Stop: Sendable {
        case reached
        case problem
        case waiting
    }

    public let mac: Stop
    public let phone: Stop
    public let internet: Stop

    public var stops: [Stop] {
        [mac, phone, internet]
    }

    public init(connection: Connection, hasInternet: Bool?) {
        switch connection {
        case .on:
            self.init(mac: .reached, phone: .reached, internet: hasInternet == false ? .problem : .reached)
        case .blocked, .appClosed, .otherPhone:
            self.init(mac: .reached, phone: .problem)
        case .noWifi, .otherNetwork:
            self.init(mac: .reached)
        case .otherTunnel, .missing:
            self.init(mac: .problem)
        case .paused:
            self.init(mac: .waiting)
        }
    }

    private init(mac: Stop, phone: Stop = .waiting, internet: Stop = .waiting) {
        self.mac = mac
        self.phone = phone
        self.internet = internet
    }
}
