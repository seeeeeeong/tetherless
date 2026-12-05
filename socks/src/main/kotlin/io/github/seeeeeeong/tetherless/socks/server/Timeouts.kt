package io.github.seeeeeeong.tetherless.socks.server

data class Timeouts(
    val connectMillis: Int = 10_000,
    val handshakeMillis: Int = 30_000,
    val idleMillis: Int = 300_000,
) {
    internal val idleCheckMillis: Int get() = minOf(idleMillis, MAX_IDLE_CHECK_MILLIS)

    private companion object {
        const val MAX_IDLE_CHECK_MILLIS = 30_000
    }
}
