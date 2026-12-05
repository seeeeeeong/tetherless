package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream

class UdpDatagram(
    val endpoint: Endpoint,
    val payload: ByteArray,
    val offset: Int = 0,
    val length: Int = payload.size - offset,
) {
    fun payloadBytes(): ByteArray = payload.copyOfRange(offset, offset + length)

    fun encode(): ByteArray = header(endpoint) + payloadBytes()

    companion object {
        private const val UNFRAGMENTED = 0
        private const val HEADER_ESTIMATE = 22

        fun header(source: Endpoint): ByteArray {
            val buffer = ByteArrayOutputStream(HEADER_ESTIMATE)
            DataOutputStream(buffer).run {
                writeShort(Socks5.RESERVED)
                writeByte(UNFRAGMENTED)
                EndpointCodec.write(this, source)
            }
            return buffer.toByteArray()
        }

        fun decode(data: ByteArray, length: Int): UdpDatagram? {
            val stream = ByteArrayInputStream(data, 0, length)
            val input = DataInputStream(stream)
            input.readUnsignedShort()
            if (input.readUnsignedByte() != UNFRAGMENTED) return null
            val endpoint = EndpointCodec.read(input)
            val remaining = stream.available()
            return UdpDatagram(endpoint, data, length - remaining, remaining)
        }
    }
}
