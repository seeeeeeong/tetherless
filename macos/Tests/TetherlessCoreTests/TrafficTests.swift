import Foundation
import Testing

@testable import TetherlessCore

struct TrafficTests {
    @Test func countsTheBytesOfAnInterface() throws {
        let before = try #require(Traffic.through(interfaceWithAddress: "127.0.0.1"))
        try sendOverLoopback(bytes: 4_000_000)
        let after = try #require(Traffic.through(interfaceWithAddress: "127.0.0.1"))
        #expect(after.received > before.received)
        #expect(after.sent > before.sent)
    }

    @Test func isUnknownWithoutTheInterface() {
        #expect(Traffic.through(interfaceWithAddress: "192.0.2.1") == nil)
    }

    private func sendOverLoopback(bytes: Int) throws {
        let descriptor = socket(AF_INET, SOCK_DGRAM, 0)
        defer { close(descriptor) }
        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = UInt16(9).bigEndian
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        let packet = [UInt8](repeating: 0, count: 8_000)
        for _ in 0..<(bytes / packet.count) {
            withUnsafePointer(to: &address) { pointer in
                pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    _ = sendto(descriptor, packet, packet.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
        }
    }
}
