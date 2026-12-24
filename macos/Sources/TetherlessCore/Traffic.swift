import Darwin

public struct Traffic: Equatable, Sendable {
    public static let tunnelAddress = "172.19.0.1"

    public let received: UInt64
    public let sent: UInt64

    public init(received: UInt64, sent: UInt64) {
        self.received = received
        self.sent = sent
    }

    public static func through(interfaceWithAddress address: String) -> Traffic? {
        guard let name = interfaceName(withAddress: address) else { return nil }
        return counters(ofInterface: if_nametoindex(name))
    }

    private static func interfaceName(withAddress address: String) -> String? {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return nil }
        defer { freeifaddrs(list) }
        let match = sequence(first: list, next: { $0?.pointee.ifa_next })
            .compactMap { $0?.pointee }
            .first { ipv4Address(of: $0) == inet_addr(address) }
        return match.map { String(cString: $0.ifa_name) }
    }

    private static func ipv4Address(of interface: ifaddrs) -> in_addr_t? {
        guard let address = interface.ifa_addr, address.pointee.sa_family == sa_family_t(AF_INET) else { return nil }
        return address.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee.sin_addr.s_addr }
    }

    private static func counters(ofInterface index: UInt32) -> Traffic? {
        var query = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, Int32(index)]
        var size = 0
        guard sysctl(&query, UInt32(query.count), nil, &size, nil, 0) == 0 else { return nil }
        var reply = [UInt8](repeating: 0, count: size)
        guard sysctl(&query, UInt32(query.count), &reply, &size, nil, 0) == 0,
            size >= MemoryLayout<if_msghdr2>.size
        else { return nil }
        let data = reply.withUnsafeBytes { $0.loadUnaligned(as: if_msghdr2.self) }.ifm_data
        return Traffic(received: data.ifi_ibytes, sent: data.ifi_obytes)
    }
}
