package io.github.seeeeeeong.tetherless.socks.protocol

import io.github.seeeeeeong.tetherless.socks.domain.Endpoint
import io.github.seeeeeeong.tetherless.socks.domain.Host
import java.io.DataInputStream
import java.io.DataOutputStream
import java.net.Inet4Address
import java.net.InetAddress

internal object EndpointCodec {
    fun read(input: DataInputStream): Endpoint {
        val host =
            when (AddressType.of(input.readUnsignedByte())) {
                AddressType.IPV4 -> Host.Address(InetAddress.getByAddress(input.readBytes(Socks5.IPV4_LENGTH)))
                AddressType.IPV6 -> Host.Address(InetAddress.getByAddress(input.readBytes(Socks5.IPV6_LENGTH)))
                AddressType.DOMAIN -> Host.Name(String(input.readBytes(input.readUnsignedByte()), Charsets.US_ASCII))
            }
        return Endpoint(host, input.readUnsignedShort())
    }

    fun write(output: DataOutputStream, endpoint: Endpoint) {
        when (val host = endpoint.host) {
            is Host.Address -> writeAddress(output, host.value)
            is Host.Name -> writeName(output, host.value)
        }
        output.writeShort(endpoint.port)
    }

    private fun writeAddress(output: DataOutputStream, address: InetAddress) {
        val type = if (address is Inet4Address) AddressType.IPV4 else AddressType.IPV6
        output.writeByte(type.code)
        output.write(address.address)
    }

    private fun writeName(output: DataOutputStream, name: String) {
        val bytes = name.toByteArray(Charsets.US_ASCII)
        require(bytes.size <= Socks5.MAX_DOMAIN_LENGTH) { "Domain name exceeds ${Socks5.MAX_DOMAIN_LENGTH} bytes" }
        output.writeByte(AddressType.DOMAIN.code)
        output.writeByte(bytes.size)
        output.write(bytes)
    }

    private fun DataInputStream.readBytes(length: Int): ByteArray = ByteArray(length).also(::readFully)
}
