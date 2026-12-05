package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.OutboundNetwork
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
    private val context: Context,
) {
    fun relay() {
        val clientSide = datagramSocket()
        val remoteSide = datagramSocket().also(context.network::bind)
        writer.reply(ReplyCode.SUCCEEDED, Endpoint.of(control.localAddress, clientSide.localPort))
        val client = UdpClient(control.inetAddress)
        context.workers.execute(UdpUpstream(clientSide, remoteSide, client, context.network)::run)
        context.workers.execute(UdpDownstream(remoteSide, clientSide, client)::run)
        awaitControlClosed()
        clientSide.close()
        remoteSide.close()
    }

    private fun datagramSocket(): DatagramSocket =
        DatagramSocket(InetSocketAddress(0)).apply {
            receiveBufferSize = SOCKET_BUFFER_SIZE
            sendBufferSize = SOCKET_BUFFER_SIZE
            context.track(this)
        }

    private fun awaitControlClosed() {
        control.soTimeout = 0
        val input = control.getInputStream()
        runCatching {
            while (input.read() != END_OF_STREAM) continue
        }
    }

    class Context(
        val workers: Executor,
        val network: OutboundNetwork,
        val track: (Closeable) -> Unit,
    )

    private companion object {
        const val END_OF_STREAM = -1
        const val SOCKET_BUFFER_SIZE = 2 * 1024 * 1024
    }
}
