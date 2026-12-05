package io.github.seeeeeeong.tetherless.socks.server

import io.github.seeeeeeong.tetherless.socks.domain.Authentication
import java.net.InetAddress

data class ServerConfig(
    val port: Int,
    val authentication: Authentication = Authentication.None,
    val bindAddress: InetAddress = InetAddress.getByName("0.0.0.0"),
    val clientPolicy: ClientPolicy = ClientPolicy.ANY,
    val connectTimeoutMillis: Int = DEFAULT_CONNECT_TIMEOUT_MILLIS,
) {
    private companion object {
        const val DEFAULT_CONNECT_TIMEOUT_MILLIS = 10_000
    }
}
