package io.github.seeeeeeong.tetherless.app.control

import io.github.seeeeeeong.tetherless.socks.server.ClientPolicy
import java.io.Closeable
import java.io.OutputStream
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import kotlin.concurrent.thread

class ControlServer(
    private val listen: InetSocketAddress,
    private val clientPolicy: ClientPolicy,
    private val handler: ControlHandler,
) : Closeable {
    private val serverSocket = ServerSocket()

    val port: Int get() = serverSocket.localPort

    fun start() {
        serverSocket.reuseAddress = true
        serverSocket.bind(listen)
        thread(name = THREAD_NAME, isDaemon = true, block = ::acceptLoop)
    }

    override fun close() {
        serverSocket.close()
    }

    private fun acceptLoop() {
        while (!serverSocket.isClosed) {
            val client = runCatching(serverSocket::accept).getOrNull() ?: return
            client.use(::serve)
        }
    }

    private fun serve(client: Socket) {
        if (clientPolicy.allows(client.inetAddress)) runCatching { answer(client) }
    }

    private fun answer(client: Socket) {
        client.soTimeout = READ_TIMEOUT_MILLIS
        val command = ControlCommand.parse(client.getInputStream().bufferedReader().readLine())
        val output = client.getOutputStream()
        when (command) {
            ControlCommand.STATUS -> output.writeLine(handler.status())
            ControlCommand.ID -> output.writeLine(handler.id())
            ControlCommand.STOP -> {
                output.writeLine(STOPPING)
                handler.stop()
            }
            null -> output.writeLine(UNKNOWN)
        }
    }

    private fun OutputStream.writeLine(text: String) {
        write("$text\n".toByteArray())
        flush()
    }

    companion object {
        const val STOPPING = "stopping"
        const val UNKNOWN = "unknown command"
        private const val READ_TIMEOUT_MILLIS = 2_000
        private const val THREAD_NAME = "control"
    }
}
