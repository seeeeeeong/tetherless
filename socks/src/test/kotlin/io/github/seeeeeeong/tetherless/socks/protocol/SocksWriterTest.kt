package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import org.junit.jupiter.api.Assertions.assertArrayEquals
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test
import java.io.OutputStream
import java.net.InetAddress

class SocksWriterTest {
    private val recorder = RecordingOutputStream()
    private val writer = SocksWriter(recorder)

    @Test
    fun `sends a reply in a single write`() {
        writer.reply(ReplyCode.SUCCEEDED, Endpoint.of(InetAddress.getByName("10.0.0.1"), 1080))

        assertEquals(1, recorder.writes.size)
        assertArrayEquals(byteArrayOf(5, 0, 0, 1, 10, 0, 0, 1, 0x04, 0x38), recorder.writes.single())
    }

    @Test
    fun `sends a method selection in a single write`() {
        writer.selectMethod(2)

        assertArrayEquals(byteArrayOf(5, 2), recorder.writes.single())
    }

    private class RecordingOutputStream : OutputStream() {
        val writes = mutableListOf<ByteArray>()

        override fun write(b: Int) {
            writes += byteArrayOf(b.toByte())
        }

        override fun write(b: ByteArray, off: Int, len: Int) {
            writes += b.copyOfRange(off, off + len)
        }
    }
}
