package io.github.seeeeeeong.tetherless.socks.server

import java.net.InetAddress
import java.net.InetSocketAddress

internal class UdpClient(private val address: InetAddress) {
    @Volatile
    var endpoint: InetSocketAddress? = null
        private set

    fun accepts(sender: InetSocketAddress): Boolean {
        val known = endpoint
        if (known != null) return known == sender
        if (sender.address != address) return false
        endpoint = sender
        return true
    }
}
