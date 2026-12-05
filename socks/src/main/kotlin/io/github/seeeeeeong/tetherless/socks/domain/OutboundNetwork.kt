package io.github.seeeeeeong.tetherless.socks.domain

import java.net.DatagramSocket
import java.net.InetAddress
import java.net.Socket

interface OutboundNetwork {
    fun resolve(host: String): InetAddress

    fun bind(socket: Socket)

    fun bind(socket: DatagramSocket)

    companion object {
        val SYSTEM: OutboundNetwork =
            object : OutboundNetwork {
                override fun resolve(host: String): InetAddress = InetAddress.getByName(host)

                override fun bind(socket: Socket) = Unit

                override fun bind(socket: DatagramSocket) = Unit
            }
    }
}
