public enum Connection: String, CaseIterable, Sendable {
    case on
    case blocked
    case paused
    case noWifi = "no-wifi"
    case otherNetwork = "other-network"
    case appClosed = "app-closed"
    case otherPhone = "other-phone"
    case otherTunnel = "other-tunnel"
    case missing
}
