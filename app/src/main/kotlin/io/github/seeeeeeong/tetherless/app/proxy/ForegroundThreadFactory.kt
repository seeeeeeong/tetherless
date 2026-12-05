package io.github.seeeeeeong.tetherless.app.proxy

import android.os.Process
import java.util.concurrent.ThreadFactory
import java.util.concurrent.atomic.AtomicInteger

internal class ForegroundThreadFactory(private val prefix: String) : ThreadFactory {
    private val counter = AtomicInteger()

    override fun newThread(task: Runnable): Thread =
        Thread({ raisePriority(); task.run() }, "$prefix-${counter.incrementAndGet()}").apply { isDaemon = true }

    private fun raisePriority() {
        runCatching { Process.setThreadPriority(Process.THREAD_PRIORITY_FOREGROUND) }
    }
}
