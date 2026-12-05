package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.support.SocksTestClient
import io.github.seeeeeeong.tetherless.socks.support.TcpEchoServer
import io.github.seeeeeeong.tetherless.socks.support.TcpTickServer
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.net.InetAddress
import java.net.InetSocketAddress

class TimeoutsTest {
    private val timeouts = Timeouts(connectMillis = 2_000, handshakeMillis = 300, idleMillis = 400)

    private fun server() =
        Socks5Server(
            ServerConfig(listen = InetSocketAddress(InetAddress.getLoopbackAddress(), 0), timeouts = timeouts),
        ).also(Socks5Server::start)

    @Test
    fun `closes a client that never finishes the handshake`() {
        server().use { server ->
            SocksTestClient(server.port).use { client ->
                assertEquals(-1, client.socket.getInputStream().read())
            }
        }
    }

    @Test
    fun `closes a relayed connection after both directions stay idle`() {
        TcpEchoServer().use { echo ->
            server().use { server ->
                SocksTestClient(server.port).anonymous().use { client ->
                    client.request(1, Endpoint.of(echo.address))

                    assertEquals(-1, client.socket.getInputStream().read())
                }
            }
        }
    }

    @Test
    fun `keeps a connection open while only one direction carries data`() {
        TcpTickServer(intervalMillis = 100).use { ticks ->
            server().use { server ->
                SocksTestClient(server.port).anonymous().use { client ->
                    client.request(1, Endpoint.of(ticks.address))
                    val received = ticksWithin(client, millis = 1_500)

                    assertTrue(received >= 10, "received $received ticks")
                }
            }
        }
    }

    private fun ticksWithin(client: SocksTestClient, millis: Long): Int {
        val input = client.socket.getInputStream()
        val deadline = System.currentTimeMillis() + millis
        var received = 0
        while (System.currentTimeMillis() < deadline && input.read() == 1) received++
        return received
    }
}
