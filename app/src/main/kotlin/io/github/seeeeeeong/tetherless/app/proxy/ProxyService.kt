package io.github.seeeeeeong.tetherless.app.proxy

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import io.github.seeeeeeong.tetherless.app.network.CellularNetwork
import io.github.seeeeeeong.tetherless.app.network.HotspotClientPolicy
import io.github.seeeeeeong.tetherless.app.settings.ProxySettings
import io.github.seeeeeeong.tetherless.socks.server.ServerConfig
import io.github.seeeeeeong.tetherless.socks.server.Socks5Server

class ProxyService : Service() {
    private var server: Socks5Server? = null
    private var cellular: CellularNetwork? = null
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        startProxy()
        return START_STICKY
    }

    override fun onDestroy() {
        server?.close()
        server = null
        cellular?.stop()
        cellular = null
        wakeLock?.release()
        wakeLock = null
        if (ProxyStateStore.state.value is ProxyState.Running) ProxyStateStore.update(ProxyState.Stopped)
        super.onDestroy()
    }

    private fun startProxy() {
        if (server != null) return
        val port = ProxySettings(this).port
        ServiceCompat.startForeground(
            this,
            ProxyNotification.ID,
            ProxyNotification.build(this, port),
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
        )
        val network = CellularNetwork(getSystemService(ConnectivityManager::class.java)).also(CellularNetwork::start)
        val candidate = Socks5Server(serverConfig(port, network), ForegroundThreadFactory(THREAD_PREFIX))
        runCatching(candidate::start)
            .onSuccess {
                server = candidate
                cellular = network
                acquireWakeLock()
                ProxyStateStore.update(ProxyState.Running(candidate.port))
            }.onFailure { failure ->
                candidate.close()
                network.stop()
                ProxyStateStore.update(ProxyState.Failed(failure.message ?: failure.javaClass.simpleName))
                stopSelf()
            }
    }

    private fun serverConfig(port: Int, network: CellularNetwork) =
        ServerConfig(
            listen = ServerConfig.anyIpv4(port),
            clientPolicy = HotspotClientPolicy,
            outbound = network,
        )

    private fun acquireWakeLock() {
        wakeLock =
            getSystemService(PowerManager::class.java)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, WAKE_LOCK_TAG)
                .apply {
                    setReferenceCounted(false)
                    acquire()
                }
    }

    companion object {
        private const val ACTION_STOP = "io.github.seeeeeeong.tetherless.STOP"
        private const val WAKE_LOCK_TAG = "tetherless:proxy"
        private const val THREAD_PREFIX = "proxy"

        fun start(context: Context) {
            ContextCompat.startForegroundService(context, Intent(context, ProxyService::class.java))
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, ProxyService::class.java))
        }

        internal fun stopIntent(context: Context): Intent =
            Intent(context, ProxyService::class.java).setAction(ACTION_STOP)
    }
}
