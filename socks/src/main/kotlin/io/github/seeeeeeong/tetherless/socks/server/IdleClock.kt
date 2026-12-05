package io.github.seeeeeeong.tetherless.socks.server

internal class IdleClock(private val timeoutMillis: Int) {
    @Volatile
    private var lastActivity = System.nanoTime()

    fun touch() {
        lastActivity = System.nanoTime()
    }

    fun expired(): Boolean = (System.nanoTime() - lastActivity) / NANOS_PER_MILLI >= timeoutMillis

    private companion object {
        const val NANOS_PER_MILLI = 1_000_000L
    }
}
