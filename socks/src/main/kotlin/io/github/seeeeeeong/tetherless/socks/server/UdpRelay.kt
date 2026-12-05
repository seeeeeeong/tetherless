package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.protocol.UdpDatagram
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.InetSocketAddress

internal class UdpRelay(
    private val socket: DatagramSocket,
    private val clientAddress: InetAddress,
) {
    private val inboundBuffer = ByteArray(MAX_DATAGRAM_SIZE)
    private val inbound = DatagramPacket(inboundBuffer, inboundBuffer.size)
    private val outboundBuffer = ByteArray(MAX_DATAGRAM_SIZE + MAX_HEADER_SIZE)
    private val outbound = DatagramPacket(outboundBuffer, outboundBuffer.size)
    private val destinations = BoundedCache<Endpoint, InetSocketAddress>(CACHE_CAPACITY)
    private val headers = BoundedCache<InetSocketAddress, ByteArray>(CACHE_CAPACITY)
    private var clientEndpoint: InetSocketAddress? = null

    fun run() {
        while (!socket.isClosed) {
            inbound.setData(inboundBuffer)
            if (runCatching { socket.receive(inbound) }.isFailure) return
            runCatching(::route)
        }
    }

    private fun route() {
        val sender = inbound.socketAddress as InetSocketAddress
        if (isFromClient(sender)) {
            clientEndpoint = sender
            forwardToRemote()
        } else {
            forwardToClient(sender)
        }
    }

    private fun isFromClient(sender: InetSocketAddress): Boolean =
        clientEndpoint?.let { it == sender } ?: (sender.address == clientAddress)

    private fun forwardToRemote() {
        val datagram = UdpDatagram.decode(inbound.data, inbound.length) ?: return
        outbound.setData(datagram.payload, datagram.offset, datagram.length)
        outbound.socketAddress = destinations.getOrPut(datagram.endpoint, datagram.endpoint::resolve)
        socket.send(outbound)
    }

    private fun forwardToClient(sender: InetSocketAddress) {
        val client = clientEndpoint ?: return
        val header = headers.getOrPut(sender) { UdpDatagram.header(Endpoint.of(sender)) }
        System.arraycopy(header, 0, outboundBuffer, 0, header.size)
        System.arraycopy(inbound.data, inbound.offset, outboundBuffer, header.size, inbound.length)
        outbound.setData(outboundBuffer, 0, header.size + inbound.length)
        outbound.socketAddress = client
        socket.send(outbound)
    }

    private companion object {
        const val MAX_DATAGRAM_SIZE = 65_535
        const val MAX_HEADER_SIZE = 262
        const val CACHE_CAPACITY = 256
    }
}
