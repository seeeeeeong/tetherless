package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream

class UdpDatagram(val endpoint: Endpoint, val payload: ByteArray) {
    fun encode(): ByteArray {
        val buffer = ByteArrayOutputStream(HEADER_ESTIMATE + payload.size)
        DataOutputStream(buffer).run {
            writeShort(Socks5.RESERVED)
            writeByte(UNFRAGMENTED)
            EndpointCodec.write(this, endpoint)
            write(payload)
        }
        return buffer.toByteArray()
    }

    companion object {
        private const val UNFRAGMENTED = 0
        private const val HEADER_ESTIMATE = 22

        fun decode(data: ByteArray, length: Int): UdpDatagram? {
            val stream = ByteArrayInputStream(data, 0, length)
            val input = DataInputStream(stream)
            input.readUnsignedShort()
            if (input.readUnsignedByte() != UNFRAGMENTED) return null
            val endpoint = EndpointCodec.read(input)
            return UdpDatagram(endpoint, ByteArray(stream.available()).also(input::readFully))
        }
    }
}
