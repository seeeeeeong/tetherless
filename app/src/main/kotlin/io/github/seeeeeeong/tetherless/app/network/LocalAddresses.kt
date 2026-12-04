package io.github.seeeeeeong.tetherless.app.network

import java.net.Inet4Address
import java.net.NetworkInterface

data class LocalAddress(val interfaceName: String, val address: String)

object LocalAddresses {
    private val excludedPrefixes = listOf("lo", "rmnet", "v4-", "tun", "dummy", "ccmni", "clat")

    fun current(): List<LocalAddress> =
        runCatching { NetworkInterface.getNetworkInterfaces()?.toList().orEmpty() }
            .getOrDefault(emptyList())
            .filter { it.isUp && excludedPrefixes.none(it.name::startsWith) }
            .flatMap(::ipv4Addresses)

    private fun ipv4Addresses(networkInterface: NetworkInterface): List<LocalAddress> =
        networkInterface.inetAddresses.toList()
            .filterIsInstance<Inet4Address>()
            .mapNotNull { address -> address.hostAddress?.let { LocalAddress(networkInterface.name, it) } }
}
