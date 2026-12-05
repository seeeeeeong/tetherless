package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.Host
import io.github.seeeeeeong.tetherless.socks.domain.OutboundNetwork
import io.github.seeeeeeong.tetherless.socks.protocol.ReplyCode
import io.github.seeeeeeong.tetherless.socks.protocol.UdpDatagram
import io.github.seeeeeeong.tetherless.socks.support.SocksTestClient
import io.github.seeeeeeong.tetherless.socks.support.TcpEchoServer
import io.github.seeeeeeong.tetherless.socks.support.UdpEchoServer
import org.junit.jupiter.api.Assertions.assertArrayEquals
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket
import java.util.concurrent.atomic.AtomicInteger

class OutboundNetworkTest {
    private val loopback = InetAddress.getLoopbackAddress()

    private class RecordingNetwork(private val loopback: InetAddress) : OutboundNetwork {
        val boundStreams = AtomicInteger()
        val boundDatagrams = AtomicInteger()

        override fun resolve(host: String): InetAddress = if (host == "phone.test") loopback else error(host)

        override fun bind(socket: Socket) {
            boundStreams.incrementAndGet()
        }

        override fun bind(socket: DatagramSocket) {
            boundDatagrams.incrementAndGet()
        }
    }

    private val network = RecordingNetwork(loopback)

    private fun server() =
        Socks5Server(ServerConfig(listen = InetSocketAddress(loopback, 0), outbound = network))
            .also(Socks5Server::start)

    @Test
    fun `dials TCP through the outbound network and its resolver`() {
        TcpEchoServer().use { echo ->
            server().use { server ->
                SocksTestClient(server.port).anonymous().use { client ->
                    val reply = client.request(1, Endpoint(Host.Name("phone.test"), echo.address.port))

                    assertEquals(ReplyCode.SUCCEEDED.code, reply.code)
                    assertEquals(1, network.boundStreams.get())
                }
            }
        }
    }

    @Test
    fun `binds only the remote facing UDP socket and still answers the client`() {
        UdpEchoServer(loopback).use { echo ->
            server().use { server ->
                SocksTestClient(server.port).anonymous().use { client ->
                    val reply = client.request(3, Endpoint.UNSPECIFIED)
                    val relay = InetSocketAddress((reply.bound.host as Host.Address).value, reply.bound.port)
                    DatagramSocket(InetSocketAddress(loopback, 0)).use { udp ->
                        udp.soTimeout = 5_000
                        val target = Endpoint(Host.Name("phone.test"), echo.address.port)
                        val outgoing = UdpDatagram(target, "hey".toByteArray()).encode()
                        udp.send(DatagramPacket(outgoing, outgoing.size, relay))
                        val incoming = DatagramPacket(ByteArray(2048), 2048).also(udp::receive)
                        val datagram = requireNotNull(UdpDatagram.decode(incoming.data, incoming.length))

                        assertArrayEquals("hey".toByteArray(), datagram.payloadBytes())
                        assertEquals(1, network.boundDatagrams.get())
                    }
                }
            }
        }
    }
}
