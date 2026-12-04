package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.protocol.Command
import io.github.seeeeeeong.tetherless.socks.protocol.ProtocolException
import io.github.seeeeeeong.tetherless.socks.protocol.ReplyCode
import io.github.seeeeeeong.tetherless.socks.protocol.Request
import io.github.seeeeeeong.tetherless.socks.protocol.Socks5
import io.github.seeeeeeong.tetherless.socks.protocol.SocksReader
import io.github.seeeeeeong.tetherless.socks.protocol.SocksWriter
import java.io.Closeable
import java.net.Socket
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.Executor

internal class ClientSession(
    private val client: Socket,
    private val config: ServerConfig,
    private val workers: Executor,
) : Closeable {
    private val resources = CopyOnWriteArrayList<Closeable>(listOf(client))
    private val reader = SocksReader(client.getInputStream())
    private val writer = SocksWriter(client.getOutputStream())

    fun run() {
        runCatching { serve() }
        close()
    }

    override fun close() {
        resources.forEach { resource -> runCatching { resource.close() } }
    }

    private fun serve() {
        if (!authenticate()) return
        val request = readRequestOrReject() ?: return
        when (request.command) {
            Command.CONNECT -> tcpRelay().relay(request.endpoint)
            Command.UDP_ASSOCIATE -> UdpAssociation(client, writer, workers, ::track).relay()
            Command.BIND -> writer.reply(ReplyCode.COMMAND_NOT_SUPPORTED)
        }
    }

    private fun authenticate(): Boolean {
        if (Socks5.METHOD_USERNAME_PASSWORD !in reader.readMethods()) {
            writer.selectMethod(Socks5.METHOD_NONE_ACCEPTABLE)
            return false
        }
        writer.selectMethod(Socks5.METHOD_USERNAME_PASSWORD)
        val accepted = config.credentials.accepts(reader.readCredentials())
        writer.authResult(accepted)
        return accepted
    }

    private fun readRequestOrReject(): Request? =
        try {
            reader.readRequest()
        } catch (rejection: ProtocolException) {
            writer.reply(rejection.reply)
            null
        }

    private fun tcpRelay() = TcpRelay(client, writer, workers, config.connectTimeoutMillis, ::track)

    private fun track(resource: Closeable) {
        resources += resource
    }
}
