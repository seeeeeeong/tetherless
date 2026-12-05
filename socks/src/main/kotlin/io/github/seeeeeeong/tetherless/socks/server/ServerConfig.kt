package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Authentication
import io.github.seeeeeeong.tetherless.socks.domain.OutboundNetwork
import java.net.InetAddress
import java.net.InetSocketAddress

data class ServerConfig(
    val listen: InetSocketAddress,
    val authentication: Authentication = Authentication.None,
    val clientPolicy: ClientPolicy = ClientPolicy.ANY,
    val outbound: OutboundNetwork = OutboundNetwork.SYSTEM,
    val timeouts: Timeouts = Timeouts(),
) {
    companion object {
        fun anyIpv4(port: Int): InetSocketAddress = InetSocketAddress(InetAddress.getByName("0.0.0.0"), port)
    }
}
