package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import java.io.DataOutputStream
import java.io.OutputStream

internal class SocksWriter(stream: OutputStream) {
    private val output = DataOutputStream(stream)

    fun selectMethod(method: Int) =
        send {
            writeByte(Socks5.VERSION)
            writeByte(method)
        }

    fun authResult(accepted: Boolean) =
        send {
            writeByte(Socks5.AUTH_VERSION)
            writeByte(if (accepted) Socks5.AUTH_SUCCEEDED else Socks5.AUTH_FAILED)
        }

    fun reply(code: ReplyCode, bound: Endpoint = Endpoint.UNSPECIFIED) =
        send {
            writeByte(Socks5.VERSION)
            writeByte(code.code)
            writeByte(Socks5.RESERVED)
            EndpointCodec.write(this, bound)
        }

    private inline fun send(block: DataOutputStream.() -> Unit) {
        output.block()
        output.flush()
    }
}
