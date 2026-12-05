package io.github.seeeeeeong.tetherless.socks.support

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.protocol.EndpointCodec
import java.io.ByteArrayOutputStream
import java.io.Closeable
import java.io.DataInputStream
import java.io.DataOutputStream
import java.net.InetAddress
import java.net.Socket

class SocksTestClient(port: Int) : Closeable {
    val socket = Socket(InetAddress.getLoopbackAddress(), port).apply { soTimeout = 5_000 }
    private val input = DataInputStream(socket.getInputStream())
    private val output = DataOutputStream(socket.getOutputStream())

    fun greet(vararg methods: Int): Int {
        output.write(byteArrayOf(5, methods.size.toByte()) + methods.map(Int::toByte))
        check(input.readUnsignedByte() == 5)
        return input.readUnsignedByte()
    }

    fun login(username: String, password: String): Int {
        output.write(byteArrayOf(1, username.length.toByte()) + username.toByteArray())
        output.write(byteArrayOf(password.length.toByte()) + password.toByteArray())
        check(input.readUnsignedByte() == 1)
        return input.readUnsignedByte()
    }

    fun request(command: Int, endpoint: Endpoint): Reply {
        val body = ByteArrayOutputStream()
        DataOutputStream(body).run {
            write(byteArrayOf(5, command.toByte(), 0))
            EndpointCodec.write(this, endpoint)
        }
        output.write(body.toByteArray())
        check(input.readUnsignedByte() == 5)
        val code = input.readUnsignedByte()
        input.readUnsignedByte()
        return Reply(code, EndpointCodec.read(input))
    }

    fun anonymous(): SocksTestClient = apply { check(greet(0) == 0) }

    fun authenticated(username: String = USERNAME, password: String = PASSWORD): SocksTestClient = apply {
        check(greet(2) == 2)
        check(login(username, password) == 0)
    }

    override fun close() = socket.close()

    data class Reply(val code: Int, val bound: Endpoint)

    companion object {
        const val USERNAME = "fold"
        const val PASSWORD = "secret"
    }
}
