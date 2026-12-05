package io.github.seeeeeeong.tetherless.app.network

import java.net.Inet4Address
import java.net.NetworkInterface

data class LocalAddress(val interfaceName: String, val address: String)

object LocalAddresses {
    fun current(): List<LocalAddress> = LocalInterfaces.lan().flatMap(::ipv4Addresses)

    private fun ipv4Addresses(networkInterface: NetworkInterface): List<LocalAddress> =
        networkInterface.inetAddresses.toList()
            .filterIsInstance<Inet4Address>()
            .mapNotNull { address -> address.hostAddress?.let { LocalAddress(networkInterface.name, it) } }
}
