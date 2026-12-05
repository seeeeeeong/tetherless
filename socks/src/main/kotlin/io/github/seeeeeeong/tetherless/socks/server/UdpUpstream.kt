package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.OutboundNetwork
import io.github.seeeeeeong.tetherless.socks.protocol.UdpDatagram
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetSocketAddress

internal class UdpUpstream(
    private val clientSide: DatagramSocket,
    private val remoteSide: DatagramSocket,
    private val client: UdpClient,
    private val network: OutboundNetwork,
) {
    private val buffer = ByteArray(UdpLimits.MAX_DATAGRAM_SIZE)
    private val inbound = DatagramPacket(buffer, buffer.size)
    private val outbound = DatagramPacket(buffer, buffer.size)
    private val destinations = BoundedCache<Endpoint, InetSocketAddress>(UdpLimits.CACHE_CAPACITY)

    fun run() {
        while (!clientSide.isClosed) {
            inbound.setData(buffer)
            if (runCatching { clientSide.receive(inbound) }.isFailure) return
            if (client.accepts(inbound.socketAddress as InetSocketAddress)) runCatching(::forward)
        }
    }

    private fun forward() {
        val datagram = UdpDatagram.decode(inbound.data, inbound.length) ?: return
        outbound.setData(datagram.payload, datagram.offset, datagram.length)
        outbound.socketAddress = destinations.getOrPut(datagram.endpoint) { datagram.endpoint.resolve(network) }
        remoteSide.send(outbound)
    }
}
