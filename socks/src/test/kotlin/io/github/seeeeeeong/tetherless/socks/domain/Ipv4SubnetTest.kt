package io.github.seeeeeeong.tetherless.socks.domain

import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.net.Inet4Address
import java.net.InetAddress

class Ipv4SubnetTest {
    private val hotspot = Ipv4Subnet(InetAddress.getByName("10.179.241.94") as Inet4Address, 24)

    @Test
    fun `contains addresses in the same network`() {
        assertTrue(hotspot.contains(InetAddress.getByName("10.179.241.176")))
    }

    @Test
    fun `excludes addresses outside the network`() {
        assertFalse(hotspot.contains(InetAddress.getByName("10.179.242.1")))
        assertFalse(hotspot.contains(InetAddress.getByName("100.64.0.1")))
    }

    @Test
    fun `excludes IPv6 addresses`() {
        assertFalse(hotspot.contains(InetAddress.getByName("2001:db8::1")))
    }

    @Test
    fun `a zero prefix contains every IPv4 address`() {
        val everything = Ipv4Subnet(InetAddress.getByName("0.0.0.0") as Inet4Address, 0)

        assertTrue(everything.contains(InetAddress.getByName("8.8.8.8")))
    }
}
