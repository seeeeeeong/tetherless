package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.protocol.ReplyCode
import io.github.seeeeeeong.tetherless.socks.protocol.SocksWriter
import java.io.Closeable
import java.io.IOException
import java.net.ConnectException
import java.net.InetSocketAddress
import java.net.NoRouteToHostException
import java.net.Socket
import java.net.SocketTimeoutException
import java.net.UnknownHostException
import java.util.concurrent.Executor
import java.util.concurrent.FutureTask

internal class TcpRelay(
    private val client: Socket,
    private val writer: SocksWriter,
    private val workers: Executor,
    private val connectTimeoutMillis: Int,
    private val track: (Closeable) -> Unit,
) {
    fun relay(endpoint: Endpoint) {
        val remote = connectOrReject(endpoint) ?: return
        track(remote)
        writer.reply(ReplyCode.SUCCEEDED, Endpoint.of(remote.localSocketAddress as InetSocketAddress))
        val upstream = FutureTask { pump(from = client, to = remote) }
        workers.execute(upstream)
        pump(from = remote, to = client)
        upstream.get()
    }

    private fun connectOrReject(endpoint: Endpoint): Socket? {
        val socket = Socket()
        return try {
            socket.tcpNoDelay = true
            socket.keepAlive = true
            socket.connect(endpoint.resolve(), connectTimeoutMillis)
            socket
        } catch (failure: IOException) {
            socket.close()
            writer.reply(replyFor(failure))
            null
        }
    }

    private fun replyFor(failure: IOException): ReplyCode =
        when (failure) {
            is ConnectException -> ReplyCode.CONNECTION_REFUSED
            is NoRouteToHostException -> ReplyCode.NETWORK_UNREACHABLE
            is UnknownHostException, is SocketTimeoutException -> ReplyCode.HOST_UNREACHABLE
            else -> ReplyCode.GENERAL_FAILURE
        }

    private fun pump(from: Socket, to: Socket) {
        runCatching { from.getInputStream().copyTo(to.getOutputStream(), BUFFER_SIZE) }
        runCatching { to.shutdownOutput() }
    }

    private companion object {
        const val BUFFER_SIZE = 32 * 1024
    }
}
