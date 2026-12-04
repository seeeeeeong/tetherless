package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Credentials
import java.net.InetAddress
import java.net.InetSocketAddress

data class ServerConfig(
    val port: Int,
    val credentials: Credentials,
    val bindAddress: InetAddress = InetSocketAddress(0).address,
    val connectTimeoutMillis: Int = DEFAULT_CONNECT_TIMEOUT_MILLIS,
) {
    private companion object {
        const val DEFAULT_CONNECT_TIMEOUT_MILLIS = 10_000
    }
}
