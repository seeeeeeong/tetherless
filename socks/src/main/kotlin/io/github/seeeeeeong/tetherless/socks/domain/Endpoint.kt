package io.github.seeeeeeong.tetherless.socks.domain

import java.net.InetAddress
import java.net.InetSocketAddress

sealed interface Host {
    data class Address(val value: InetAddress) : Host

    data class Name(val value: String) : Host
}

data class Endpoint(val host: Host, val port: Int) {
    fun resolve(network: OutboundNetwork = OutboundNetwork.SYSTEM): InetSocketAddress =
        when (host) {
            is Host.Address -> InetSocketAddress(host.value, port)
            is Host.Name -> InetSocketAddress(network.resolve(host.value), port)
        }

    companion object {
        val UNSPECIFIED = Endpoint(Host.Address(InetAddress.getByAddress(ByteArray(4))), 0)

        fun of(address: InetSocketAddress): Endpoint = Endpoint(Host.Address(address.address), address.port)

        fun of(address: InetAddress, port: Int): Endpoint = Endpoint(Host.Address(address), port)
    }
}
