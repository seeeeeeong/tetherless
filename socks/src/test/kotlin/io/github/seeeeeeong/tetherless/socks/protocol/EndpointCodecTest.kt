package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.Host
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test
import org.junit.jupiter.api.assertThrows
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.net.InetAddress

class EndpointCodecTest {
    @Test
    fun `round trips an IPv4 endpoint`() {
        assertRoundTrip(Endpoint(Host.Address(InetAddress.getByName("172.20.10.1")), 1080))
    }

    @Test
    fun `round trips an IPv6 endpoint`() {
        assertRoundTrip(Endpoint(Host.Address(InetAddress.getByName("2001:db8::1")), 443))
    }

    @Test
    fun `round trips a domain endpoint`() {
        assertRoundTrip(Endpoint(Host.Name("example.com"), 80))
    }

    @Test
    fun `rejects an unknown address type`() {
        val input = DataInputStream(ByteArrayInputStream(byteArrayOf(0x09, 0, 0)))

        val rejection = assertThrows<ProtocolException> { EndpointCodec.read(input) }

        assertEquals(ReplyCode.ADDRESS_TYPE_NOT_SUPPORTED, rejection.reply)
    }

    private fun assertRoundTrip(endpoint: Endpoint) {
        val bytes = ByteArrayOutputStream().also { EndpointCodec.write(DataOutputStream(it), endpoint) }.toByteArray()

        assertEquals(endpoint, EndpointCodec.read(DataInputStream(ByteArrayInputStream(bytes))))
    }
}
