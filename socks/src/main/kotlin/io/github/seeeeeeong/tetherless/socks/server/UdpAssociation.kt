package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.protocol.ReplyCode
import io.github.seeeeeeong.tetherless.socks.protocol.SocksWriter
import java.io.Closeable
import java.net.DatagramSocket
import java.net.InetSocketAddress
import java.net.Socket
import java.util.concurrent.Executor

internal class UdpAssociation(
    private val control: Socket,
    private val writer: SocksWriter,
    private val workers: Executor,
    private val track: (Closeable) -> Unit,
) {
    fun relay() {
        val socket = DatagramSocket(InetSocketAddress(0))
        socket.receiveBufferSize = SOCKET_BUFFER_SIZE
        socket.sendBufferSize = SOCKET_BUFFER_SIZE
        track(socket)
        writer.reply(ReplyCode.SUCCEEDED, Endpoint.of(control.localAddress, socket.localPort))
        workers.execute(UdpRelay(socket, control.inetAddress)::run)
        awaitControlClosed()
        socket.close()
    }

    private fun awaitControlClosed() {
        val input = control.getInputStream()
        runCatching {
            while (input.read() != END_OF_STREAM) continue
        }
    }

    private companion object {
        const val END_OF_STREAM = -1
        const val SOCKET_BUFFER_SIZE = 2 * 1024 * 1024
    }
}
