package io.github.seeeeeeong.tetherless.app.proxy

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import io.github.seeeeeeong.tetherless.app.settings.ProxySettings

class ProxyService : Service() {
    private var session: ProxySession? = null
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
        session?.close()
        session = null
        wakeLock?.release()
        wakeLock = null
        if (ProxyStateStore.state.value is ProxyState.Running) ProxyStateStore.update(ProxyState.Stopped)
        super.onDestroy()
    }

    private fun startProxy() {
        if (session != null) return
        val settings = ProxySettings(this)
        ServiceCompat.startForeground(
            this,
            ProxyNotification.ID,
            ProxyNotification.build(this, settings.port),
            ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
        )
        val candidate = ProxySession(this, settings, ::requestStop)
        runCatching(candidate::start)
            .onSuccess {
                session = candidate
                acquireWakeLock()
                ProxyStateStore.update(ProxyState.Running(candidate.port, candidate.cellularBound))
            }.onFailure { failure ->
                candidate.close()
                ProxyStateStore.update(ProxyState.Failed(failure.message ?: failure.javaClass.simpleName))
                stopSelf()
            }
    }

    private fun requestStop() {
        ContextCompat.getMainExecutor(this).execute { stopSelf() }
    }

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
