package io.github.seeeeeeong.tetherless.app.proxy

import android.content.Context
import android.net.ConnectivityManager
import android.os.SystemClock
import io.github.seeeeeeong.tetherless.app.control.ControlHandler
import io.github.seeeeeeong.tetherless.app.control.ControlServer
import io.github.seeeeeeong.tetherless.app.network.CellularNetwork
import io.github.seeeeeeong.tetherless.app.network.HotspotClientPolicy
import io.github.seeeeeeong.tetherless.app.network.HotspotMonitor
import io.github.seeeeeeong.tetherless.app.settings.ProxySettings
import io.github.seeeeeeong.tetherless.socks.server.ServerConfig
import io.github.seeeeeeong.tetherless.socks.server.Socks5Server
import java.io.Closeable
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

internal class ProxySession(
    context: Context,
    private val settings: ProxySettings,
    private val onStopRequest: () -> Unit,
) : Closeable {
    val port: Int = settings.port

    private val connectivity = context.getSystemService(ConnectivityManager::class.java)
    private val cellular = CellularNetwork(connectivity, ProxyStateStore::markCellular)
    private val hotspot = HotspotMonitor(connectivity)
    private val absence = AbsenceTimer(HOTSPOT_GRACE_MILLIS)
    private val socks =
        Socks5Server(
            ServerConfig(listen = ServerConfig.anyIpv4(port), clientPolicy = HotspotClientPolicy, outbound = cellular),
            ForegroundThreadFactory(THREAD_PREFIX),
        )
    private val control = ControlServer(ServerConfig.anyIpv4(port + 1), HotspotClientPolicy, Commands())
    private val watchdog: ScheduledExecutorService = Executors.newSingleThreadScheduledExecutor()

    val cellularBound: Boolean get() = cellular.isBound

    fun start() {
        cellular.start()
        hotspot.start()
        socks.start()
        control.start()
        watchdog.scheduleWithFixedDelay(::checkHotspot, CHECK_MILLIS, CHECK_MILLIS, TimeUnit.MILLISECONDS)
    }

    override fun close() {
        watchdog.shutdownNow()
        control.close()
        socks.close()
        hotspot.stop()
        cellular.stop()
    }

    private fun checkHotspot() {
        if (absence.expired(hotspot.isOn(), SystemClock.elapsedRealtime())) onStopRequest()
    }

    private inner class Commands : ControlHandler {
        override fun status(): String = "running $port ${socks.activeSessions}"

        override fun id(): String = settings.phoneId

        override fun stop() = onStopRequest()
    }

    private companion object {
        const val THREAD_PREFIX = "proxy"
        const val CHECK_MILLIS = 30_000L
        const val HOTSPOT_GRACE_MILLIS = 5 * 60_000L
    }
}
