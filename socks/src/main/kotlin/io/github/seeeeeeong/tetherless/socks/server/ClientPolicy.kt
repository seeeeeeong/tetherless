package io.github.seeeeeeong.tetherless.socks.server

import java.net.Inet4Address
import java.net.InetAddress

fun interface ClientPolicy {
    fun allows(address: InetAddress): Boolean

    companion object {
        val ANY = ClientPolicy { true }
        val PRIVATE_IPV4 = ClientPolicy { it is Inet4Address && it.isSiteLocalAddress }
    }
}
