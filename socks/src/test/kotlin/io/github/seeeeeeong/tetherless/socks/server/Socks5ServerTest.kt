package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Authentication
import io.github.seeeeeeong.tetherless.socks.domain.Credentials
import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.Host
import io.github.seeeeeeong.tetherless.socks.protocol.ReplyCode
import io.github.seeeeeeong.tetherless.socks.protocol.UdpDatagram
import io.github.seeeeeeong.tetherless.socks.support.SocksTestClient
import io.github.seeeeeeong.tetherless.socks.support.SocksTestClient.Companion.PASSWORD
import io.github.seeeeeeong.tetherless.socks.support.SocksTestClient.Companion.USERNAME
import io.github.seeeeeeong.tetherless.socks.support.TcpEchoServer
import io.github.seeeeeeong.tetherless.socks.support.UdpEchoServer
import org.junit.jupiter.api.AfterEach
import org.junit.jupiter.api.Assertions.assertArrayEquals
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket

class Socks5ServerTest {
    private lateinit var server: Socks5Server

    @BeforeEach
    fun startServer() {
        val config =
            ServerConfig(
                port = 0,
                authentication = Authentication.UsernamePassword(Credentials(USERNAME, PASSWORD)),
                bindAddress = InetAddress.getLoopbackAddress(),
            )
        server = Socks5Server(config).also(Socks5Server::start)
    }

    @AfterEach
    fun stopServer() = server.close()

    @Test
    fun `refuses clients that do not offer username and password`() {
        SocksTestClient(server.port).use { client ->
            assertEquals(0xFF, client.greet(0))
        }
    }

    @Test
    fun `rejects a wrong password`() {
        SocksTestClient(server.port).use { client ->
            client.greet(2)

            assertEquals(1, client.login(USERNAME, "wrong"))
        }
    }

    @Test
    fun `relays a TCP connection`() {
        TcpEchoServer().use { echo ->
            SocksTestClient(server.port).authenticated().use { client ->
                val reply = client.request(1, Endpoint.of(echo.address))
                client.socket.getOutputStream().write("hello".toByteArray())
                val echoed = ByteArray(5).also { client.socket.getInputStream().readNBytes(it, 0, it.size) }

                assertEquals(ReplyCode.SUCCEEDED.code, reply.code)
                assertEquals("hello", String(echoed))
            }
        }
    }

    @Test
    fun `reports a refused TCP connection`() {
        val closedPort = ServerSocket(0).use { it.localPort }
        SocksTestClient(server.port).authenticated().use { client ->
            val reply = client.request(1, Endpoint.of(InetAddress.getLoopbackAddress(), closedPort))

            assertEquals(ReplyCode.CONNECTION_REFUSED.code, reply.code)
        }
    }

    @Test
    fun `does not support BIND`() {
        SocksTestClient(server.port).authenticated().use { client ->
            val reply = client.request(2, Endpoint.of(InetAddress.getLoopbackAddress(), 1))

            assertEquals(ReplyCode.COMMAND_NOT_SUPPORTED.code, reply.code)
        }
    }

    @Test
    fun `relays UDP datagrams in both directions`() {
        UdpEchoServer(InetAddress.getByName("::1")).use { echo ->
            SocksTestClient(server.port).authenticated().use { client ->
                val reply = client.request(3, Endpoint.UNSPECIFIED)
                val relay = (reply.bound.host as Host.Address).value
                DatagramSocket(InetSocketAddress(InetAddress.getLoopbackAddress(), 0)).use { udp ->
                    udp.soTimeout = 5_000
                    val outgoing = UdpDatagram(Endpoint.of(echo.address), "ping".toByteArray()).encode()
                    udp.send(DatagramPacket(outgoing, outgoing.size, relay, reply.bound.port))
                    val incoming = DatagramPacket(ByteArray(2048), 2048).also(udp::receive)
                    val datagram = requireNotNull(UdpDatagram.decode(incoming.data, incoming.length))

                    assertEquals(ReplyCode.SUCCEEDED.code, reply.code)
                    assertEquals(echo.address.port, datagram.endpoint.port)
                    assertArrayEquals("ping".toByteArray(), datagram.payloadBytes())
                }
            }
        }
    }
}
