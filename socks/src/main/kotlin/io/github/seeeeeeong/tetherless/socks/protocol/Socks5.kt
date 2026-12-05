package io.github.seeeeeeong.tetherless.socks.protocol

internal object Socks5 {
    const val VERSION = 0x05
    const val AUTH_VERSION = 0x01
    const val METHOD_NO_AUTHENTICATION = 0x00
    const val METHOD_USERNAME_PASSWORD = 0x02
    const val METHOD_NONE_ACCEPTABLE = 0xFF
    const val AUTH_SUCCEEDED = 0x00
    const val AUTH_FAILED = 0x01
    const val RESERVED = 0x00
    const val IPV4_LENGTH = 4
    const val IPV6_LENGTH = 16
    const val MAX_DOMAIN_LENGTH = 255
}

enum class Command(val code: Int) {
    CONNECT(0x01),
    BIND(0x02),
    UDP_ASSOCIATE(0x03),
    ;

    companion object {
        fun of(code: Int): Command =
            entries.firstOrNull { it.code == code } ?: throw ProtocolException(ReplyCode.COMMAND_NOT_SUPPORTED)
    }
}

enum class ReplyCode(val code: Int) {
    SUCCEEDED(0x00),
    GENERAL_FAILURE(0x01),
    NETWORK_UNREACHABLE(0x03),
    HOST_UNREACHABLE(0x04),
    CONNECTION_REFUSED(0x05),
    COMMAND_NOT_SUPPORTED(0x07),
    ADDRESS_TYPE_NOT_SUPPORTED(0x08),
}

internal enum class AddressType(val code: Int) {
    IPV4(0x01),
    DOMAIN(0x03),
    IPV6(0x04),
    ;

    companion object {
        fun of(code: Int): AddressType =
            entries.firstOrNull { it.code == code } ?: throw ProtocolException(ReplyCode.ADDRESS_TYPE_NOT_SUPPORTED)
    }
}
