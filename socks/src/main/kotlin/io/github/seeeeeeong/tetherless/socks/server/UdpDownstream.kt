package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.protocol.UdpDatagram
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetSocketAddress

internal class UdpDownstream(
    private val remoteSide: DatagramSocket,
    private val clientSide: DatagramSocket,
    private val client: UdpClient,
) {
    private val inboundBuffer = ByteArray(UdpLimits.MAX_DATAGRAM_SIZE)
    private val inbound = DatagramPacket(inboundBuffer, inboundBuffer.size)
    private val outboundBuffer = ByteArray(UdpLimits.MAX_DATAGRAM_SIZE + UdpLimits.MAX_HEADER_SIZE)
    private val outbound = DatagramPacket(outboundBuffer, outboundBuffer.size)
    private val headers = BoundedCache<InetSocketAddress, ByteArray>(UdpLimits.CACHE_CAPACITY)

    fun run() {
        while (!remoteSide.isClosed) {
            inbound.setData(inboundBuffer)
            if (runCatching { remoteSide.receive(inbound) }.isFailure) return
            runCatching(::forward)
        }
    }

    private fun forward() {
        val target = client.endpoint ?: return
        val sender = inbound.socketAddress as InetSocketAddress
        val header = headers.getOrPut(sender) { UdpDatagram.header(Endpoint.of(sender)) }
        System.arraycopy(header, 0, outboundBuffer, 0, header.size)
        System.arraycopy(inbound.data, inbound.offset, outboundBuffer, header.size, inbound.length)
        outbound.setData(outboundBuffer, 0, header.size + inbound.length)
        outbound.socketAddress = target
        clientSide.send(outbound)
    }
}
