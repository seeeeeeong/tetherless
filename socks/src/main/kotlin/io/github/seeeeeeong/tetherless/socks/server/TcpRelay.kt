package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.OutboundNetwork
import io.github.seeeeeeong.tetherless.socks.protocol.ReplyCode
import io.github.seeeeeeong.tetherless.socks.protocol.SocksWriter
import java.io.Closeable
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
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
    private val context: Context,
) {
    private val idle = IdleClock(context.timeouts.idleMillis)

    fun relay(endpoint: Endpoint) {
        val remote = connectOrReject(endpoint) ?: return
        context.track(remote)
        writer.reply(ReplyCode.SUCCEEDED, Endpoint.of(remote.localSocketAddress as InetSocketAddress))
        client.soTimeout = context.timeouts.idleCheckMillis
        remote.soTimeout = context.timeouts.idleCheckMillis
        val upstream = FutureTask { pump(from = client, to = remote) }
        context.workers.execute(upstream)
        pump(from = remote, to = client)
        upstream.get()
    }

    private fun connectOrReject(endpoint: Endpoint): Socket? {
        val socket = Socket()
        return try {
            socket.tcpNoDelay = true
            socket.keepAlive = true
            context.network.bind(socket)
            socket.connect(endpoint.resolve(context.network), context.timeouts.connectMillis)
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
        runCatching { transfer(from.getInputStream(), to.getOutputStream()) }
        runCatching { to.shutdownOutput() }
    }

    private fun transfer(input: InputStream, output: OutputStream) {
        val buffer = ByteArray(BUFFER_SIZE)
        while (true) {
            val count = readUnlessIdle(input, buffer)
            if (count == END_OF_STREAM) return
            output.write(buffer, 0, count)
            idle.touch()
        }
    }

    private fun readUnlessIdle(input: InputStream, buffer: ByteArray): Int {
        var count = readWithinCheck(input, buffer)
        while (count == null) {
            if (idle.expired()) throw SocketTimeoutException("Idle for ${context.timeouts.idleMillis} ms")
            count = readWithinCheck(input, buffer)
        }
        idle.touch()
        return count
    }

    private fun readWithinCheck(input: InputStream, buffer: ByteArray): Int? =
        try {
            input.read(buffer)
        } catch (expected: SocketTimeoutException) {
            null
        }

    class Context(
        val workers: Executor,
        val network: OutboundNetwork,
        val timeouts: Timeouts,
        val track: (Closeable) -> Unit,
    )

    private companion object {
        const val BUFFER_SIZE = 64 * 1024
        const val END_OF_STREAM = -1
    }
}
