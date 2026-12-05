package io.github.seeeeeeong.tetherless.socks.domain

import java.net.Inet4Address
import java.net.InetAddress
import java.nio.ByteBuffer

class Ipv4Subnet(address: Inet4Address, prefixLength: Int) {
    private val mask = if (prefixLength == 0) 0 else ALL_BITS shl (IPV4_BITS - prefixLength)
    private val network = address.toBits() and mask

    fun contains(candidate: InetAddress): Boolean = candidate is Inet4Address && candidate.toBits() and mask == network

    private companion object {
        const val IPV4_BITS = 32
        const val ALL_BITS = -1
    }
}

private fun Inet4Address.toBits(): Int = ByteBuffer.wrap(address).int
