package io.github.seeeeeeong.tetherless.socks.server

import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.net.InetAddress

class ClientPolicyTest {
    @Test
    fun `private IPv4 policy accepts hotspot addresses`() {
        assertTrue(ClientPolicy.PRIVATE_IPV4.allows(InetAddress.getByName("10.179.241.176")))
        assertTrue(ClientPolicy.PRIVATE_IPV4.allows(InetAddress.getByName("172.20.10.2")))
    }

    @Test
    fun `private IPv4 policy rejects tailnet, public and IPv6 addresses`() {
        assertFalse(ClientPolicy.PRIVATE_IPV4.allows(InetAddress.getByName("100.64.0.1")))
        assertFalse(ClientPolicy.PRIVATE_IPV4.allows(InetAddress.getByName("8.8.8.8")))
        assertFalse(ClientPolicy.PRIVATE_IPV4.allows(InetAddress.getByName("fd7a:115c:a1e0::1")))
    }
}
