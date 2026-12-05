package io.github.seeeeeeong.tetherless.socks.server

import java.io.Closeable
import java.net.ServerSocket
import java.net.Socket
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.ThreadFactory

class Socks5Server(
    private val config: ServerConfig,
    threadFactory: ThreadFactory = DaemonThreadFactory("socks"),
) : Closeable {
    private val workers: ExecutorService = Executors.newCachedThreadPool(threadFactory)
    private val serverSocket = ServerSocket()
    private val sessions = ConcurrentHashMap.newKeySet<ClientSession>()

    val port: Int get() = serverSocket.localPort

    val activeSessions: Int get() = sessions.size

    fun start() {
        serverSocket.reuseAddress = true
        serverSocket.bind(config.listen)
        workers.execute(::acceptLoop)
    }

    override fun close() {
        serverSocket.close()
        sessions.forEach(ClientSession::close)
        workers.shutdownNow()
    }

    private fun acceptLoop() {
        while (!serverSocket.isClosed) {
            val client = acceptOrNull() ?: return
            if (config.clientPolicy.allows(client.inetAddress)) {
                serve(ClientSession(client, config, workers))
            } else {
                client.close()
            }
        }
    }

    private fun acceptOrNull(): Socket? =
        runCatching {
            serverSocket.accept().apply {
                tcpNoDelay = true
                soTimeout = config.timeouts.handshakeMillis
            }
        }.getOrNull()

    private fun serve(session: ClientSession) {
        sessions += session
        workers.execute {
            try {
                session.run()
            } finally {
                sessions -= session
            }
        }
    }
}
