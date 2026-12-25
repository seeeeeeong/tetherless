package io.github.seeeeeeong.tetherless.socks.support

import java.io.Closeable
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import kotlin.concurrent.thread

class TcpEchoServer(private val answersAtTheEnd: Boolean = false) : Closeable {
    private val server = ServerSocket(0, 0, InetAddress.getLoopbackAddress())
    val address: InetSocketAddress get() = server.localSocketAddress as InetSocketAddress

    init {
        thread(isDaemon = true) {
            while (!server.isClosed) {
                val socket = runCatching { server.accept() }.getOrNull() ?: break
                thread(isDaemon = true) { socket.use(::echo) }
            }
        }
    }

    private fun echo(socket: Socket) {
        val received = socket.getInputStream()
        val answer = if (answersAtTheEnd) received.readAllBytes().inputStream() else received
        answer.copyTo(socket.getOutputStream())
    }

    override fun close() = server.close()
}

class UdpEchoServer(bind: InetAddress) : Closeable {
    private val socket = DatagramSocket(InetSocketAddress(bind, 0))
    val address: InetSocketAddress get() = socket.localSocketAddress as InetSocketAddress

    init {
        thread(isDaemon = true) {
            val buffer = ByteArray(2048)
            while (!socket.isClosed) {
                val packet = DatagramPacket(buffer, buffer.size)
                if (runCatching { socket.receive(packet) }.isFailure) break
                socket.send(DatagramPacket(packet.data, packet.length, packet.socketAddress))
            }
        }
    }

    override fun close() = socket.close()
}

class TcpTickServer(private val intervalMillis: Long) : Closeable {
    private val server = ServerSocket(0, 0, InetAddress.getLoopbackAddress())
    val address: InetSocketAddress get() = server.localSocketAddress as InetSocketAddress

    init {
        thread(isDaemon = true) {
            while (!server.isClosed) {
                val socket = runCatching { server.accept() }.getOrNull() ?: break
                thread(isDaemon = true) { tick(socket) }
            }
        }
    }

    private fun tick(socket: Socket) {
        socket.use {
            runCatching {
                while (true) {
                    it.getOutputStream().write(1)
                    Thread.sleep(intervalMillis)
                }
            }
        }
    }

    override fun close() = server.close()
}
