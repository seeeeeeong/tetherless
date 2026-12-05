package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.Host
import org.junit.jupiter.api.Assertions.assertArrayEquals
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Test

class UdpDatagramTest {
    @Test
    fun `decodes what it encodes`() {
        val datagram = UdpDatagram(Endpoint(Host.Name("dns.google"), 53), byteArrayOf(1, 2, 3))
        val encoded = datagram.encode()

        val decoded = requireNotNull(UdpDatagram.decode(encoded, encoded.size))

        assertEquals(datagram.endpoint, decoded.endpoint)
        assertArrayEquals(datagram.payloadBytes(), decoded.payloadBytes())
    }

    @Test
    fun `drops fragmented datagrams`() {
        val encoded = UdpDatagram(Endpoint(Host.Name("dns.google"), 53), byteArrayOf(1)).encode()
        encoded[2] = 1

        assertNull(UdpDatagram.decode(encoded, encoded.size))
    }
}
