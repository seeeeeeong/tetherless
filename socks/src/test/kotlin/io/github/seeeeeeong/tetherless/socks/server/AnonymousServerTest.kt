package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.Host
import io.github.seeeeeeong.tetherless.socks.protocol.ReplyCode
import io.github.seeeeeeong.tetherless.socks.protocol.UdpDatagram
import io.github.seeeeeeong.tetherless.socks.support.SocksTestClient
import io.github.seeeeeeong.tetherless.socks.support.TcpEchoServer
import io.github.seeeeeeong.tetherless.socks.support.UdpEchoServer
import org.junit.jupiter.api.Assertions.assertArrayEquals
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import java.io.IOException
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.InetSocketAddress

class AnonymousServerTest {
    private val loopback = InetAddress.getLoopbackAddress()

    private fun server(policy: ClientPolicy = ClientPolicy.ANY) =
        Socks5Server(ServerConfig(listen = InetSocketAddress(loopback, 0), clientPolicy = policy))
            .also(Socks5Server::start)

    @Test
    fun `accepts clients without authentication`() {
        server().use { server ->
            SocksTestClient(server.port).use { client ->
                assertEquals(0, client.greet(0))
            }
        }
    }

    @Test
    fun `refuses clients that only offer username and password`() {
        server().use { server ->
            SocksTestClient(server.port).use { client ->
                assertEquals(0xFF, client.greet(2))
            }
        }
    }

    @Test
    fun `closes connections the client policy rejects`() {
        server(policy = { false }).use { server ->
            SocksTestClient(server.port).use { client ->
                assertThrows<IOException> { client.greet(0) }
            }
        }
    }

    @Test
    fun `relays a TCP connection to a domain`() {
        TcpEchoServer().use { echo ->
            server().use { server ->
                SocksTestClient(server.port).anonymous().use { client ->
                    val reply = client.request(1, Endpoint(Host.Name("localhost"), echo.address.port))
                    client.socket.getOutputStream().write("hi".toByteArray())
                    val echoed = ByteArray(2).also { client.socket.getInputStream().readNBytes(it, 0, it.size) }

                    assertEquals(ReplyCode.SUCCEEDED.code, reply.code)
                    assertEquals("hi", String(echoed))
                }
            }
        }
    }

    @Test
    fun `delivers the answer to a client that has finished sending`() {
        TcpEchoServer(answersAtTheEnd = true).use { echo ->
            server().use { server ->
                SocksTestClient(server.port).anonymous().use { client ->
                    client.request(1, Endpoint.of(echo.address))
                    client.socket.getOutputStream().write("hi".toByteArray())
                    client.socket.shutdownOutput()

                    assertEquals("hi", String(client.socket.getInputStream().readAllBytes()))
                }
            }
        }
    }

    @Test
    fun `relays repeated UDP datagrams to a domain`() {
        UdpEchoServer(loopback).use { echo ->
            server().use { server ->
                SocksTestClient(server.port).anonymous().use { client ->
                    val reply = client.request(3, Endpoint.UNSPECIFIED)
                    val relay = InetSocketAddress((reply.bound.host as Host.Address).value, reply.bound.port)
                    DatagramSocket(InetSocketAddress(loopback, 0)).use { udp ->
                        udp.soTimeout = 5_000
                        repeat(3) { round ->
                            val message = "round-$round".toByteArray()
                            val target = Endpoint(Host.Name("localhost"), echo.address.port)
                            val outgoing = UdpDatagram(target, message).encode()
                            udp.send(DatagramPacket(outgoing, outgoing.size, relay))
                            val incoming = DatagramPacket(ByteArray(2048), 2048).also(udp::receive)
                            val datagram = requireNotNull(UdpDatagram.decode(incoming.data, incoming.length))

                            assertArrayEquals(message, datagram.payloadBytes())
                        }
                    }
                }
            }
        }
    }
}
