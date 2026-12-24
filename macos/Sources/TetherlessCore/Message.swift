public enum Message: String, CaseIterable, Sendable {
    case on
    case noInternet = "no-internet"
    case blocked
    case paused
    case waiting
    case appClosed = "app-closed"
    case otherPhone = "other-phone"
    case otherTunnel = "other-tunnel"
    case missing

    public init(connection: Connection, hasInternet: Bool?) {
        switch connection {
        case .on: self = hasInternet == false ? .noInternet : .on
        case .blocked: self = .blocked
        case .paused: self = .paused
        case .noWifi, .otherNetwork: self = .waiting
        case .appClosed: self = .appClosed
        case .otherPhone: self = .otherPhone
        case .otherTunnel: self = .otherTunnel
        case .missing: self = .missing
        }
    }

    public var command: String? {
        switch self {
        case .otherPhone, .missing: "tetherless auto"
        default: nil
        }
    }
}
