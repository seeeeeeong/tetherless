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
    @Volatile
    private var clientEndpoint: InetSocketAddress? = null

    fun run() {
        val buffer = ByteArray(MAX_DATAGRAM_SIZE)
        val packet = DatagramPacket(buffer, buffer.size)
        while (!socket.isClosed) {
            packet.setData(buffer)
            if (runCatching { socket.receive(packet) }.isFailure) return
            runCatching { route(packet) }
        }
    }

    private fun route(packet: DatagramPacket) {
        val sender = packet.socketAddress as InetSocketAddress
        if (isFromClient(sender)) {
            clientEndpoint = sender
            forwardToRemote(packet)
        } else {
            forwardToClient(packet, sender)
        }
    }

    private fun isFromClient(sender: InetSocketAddress): Boolean =
        clientEndpoint?.let { it == sender } ?: (sender.address == clientAddress)

    private fun forwardToRemote(packet: DatagramPacket) {
        val datagram = UdpDatagram.decode(packet.data, packet.length) ?: return
        socket.send(DatagramPacket(datagram.payload, datagram.payload.size, datagram.endpoint.resolve()))
    }

    private fun forwardToClient(packet: DatagramPacket, sender: InetSocketAddress) {
        val client = clientEndpoint ?: return
        val payload = packet.data.copyOfRange(packet.offset, packet.offset + packet.length)
        val encoded = UdpDatagram(Endpoint.of(sender), payload).encode()
        socket.send(DatagramPacket(encoded, encoded.size, client))
    }

    private companion object {
        const val MAX_DATAGRAM_SIZE = 65_535
    }
}
