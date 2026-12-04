package io.github.seeeeeeong.tetherless.socks.server

import java.util.concurrent.ThreadFactory
import java.util.concurrent.atomic.AtomicInteger

internal class DaemonThreadFactory(private val prefix: String) : ThreadFactory {
    private val counter = AtomicInteger()

    override fun newThread(task: Runnable): Thread =
        Thread(task, "$prefix-${counter.incrementAndGet()}").apply { isDaemon = true }
}
