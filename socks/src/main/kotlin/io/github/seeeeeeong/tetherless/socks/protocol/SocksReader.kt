package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Credentials
import java.io.DataInputStream
import java.io.IOException
import java.io.InputStream

internal class SocksReader(stream: InputStream) {
    private val input = DataInputStream(stream)

    fun readMethods(): Set<Int> {
        expectVersion(Socks5.VERSION)
        val count = input.readUnsignedByte()
        return List(count) { input.readUnsignedByte() }.toSet()
    }

    fun readCredentials(): Credentials {
        expectVersion(Socks5.AUTH_VERSION)
        return Credentials(username = readShortString(), password = readShortString())
    }

    fun readRequest(): Request {
        expectVersion(Socks5.VERSION)
        val command = Command.of(input.readUnsignedByte())
        input.readUnsignedByte()
        return Request(command, EndpointCodec.read(input))
    }

    private fun expectVersion(expected: Int) {
        val actual = input.readUnsignedByte()
        if (actual != expected) throw IOException("Unexpected SOCKS version $actual")
    }

    private fun readShortString(): String {
        val bytes = ByteArray(input.readUnsignedByte())
        input.readFully(bytes)
        return String(bytes, Charsets.UTF_8)
    }
}
