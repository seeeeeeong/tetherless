package io.github.seeeeeeong.tetherless.app.ui

import android.Manifest
import android.content.pm.PackageManager
import android.graphics.Color
import android.net.ConnectivityManager
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import io.github.seeeeeeong.tetherless.app.network.HotspotMonitor
import io.github.seeeeeeong.tetherless.app.network.LocalAddress
import io.github.seeeeeeong.tetherless.app.proxy.ProxyService
import io.github.seeeeeeong.tetherless.app.proxy.ProxyState
import io.github.seeeeeeong.tetherless.app.proxy.ProxyStateStore
import io.github.seeeeeeong.tetherless.app.settings.ProxySettings
import io.github.seeeeeeong.tetherless.app.system.BatteryOptimization
import io.github.seeeeeeong.tetherless.app.system.HotspotSettings
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    private val settings by lazy { ProxySettings(this) }
    private val hotspot by lazy { HotspotMonitor(getSystemService(ConnectivityManager::class.java)) }
    private var batteryExempt by mutableStateOf(true)
    private var hotspotAddresses by mutableStateOf(emptyList<LocalAddress>())
    private var portText by mutableStateOf("")
    private var stoppedByUser = false

    private val notificationPermission =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { ProxyService.start(this) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        portText = settings.port.toString()
        stoppedByUser = savedInstanceState?.getBoolean(KEY_STOPPED_BY_USER) ?: false
        enableEdgeToEdge(SystemBarStyle.dark(Color.TRANSPARENT), SystemBarStyle.dark(Color.TRANSPARENT))
        setContent {
            val proxy by ProxyStateStore.state.collectAsStateWithLifecycle()
            TetherlessTheme {
                ProxyScreen(
                    state = ProxyScreenState(proxy, batteryExempt, portText, hotspotAddresses),
                    actions =
                        ProxyScreenActions(
                            onToggle = { toggle(proxy) },
                            onPortChange = ::changePort,
                            onRequestBatteryExemption = { BatteryOptimization.requestExemption(this) },
                            onOpenHotspotSettings = { HotspotSettings.open(this) },
                        ),
                )
            }
        }
        lifecycleScope.launch { repeatOnLifecycle(Lifecycle.State.STARTED) { watchSurroundings() } }
    }

    override fun onStart() {
        super.onStart()
        if (!stoppedByUser && ProxyStateStore.state.value !is ProxyState.Running) start()
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        stoppedByUser = false
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putBoolean(KEY_STOPPED_BY_USER, stoppedByUser)
    }

    private suspend fun watchSurroundings() {
        hotspot.start()
        try {
            while (true) {
                hotspotAddresses = hotspot.addresses()
                batteryExempt = BatteryOptimization.isExempt(this)
                delay(REFRESH_MILLIS)
            }
        } finally {
            hotspot.stop()
        }
    }

    private fun changePort(text: String) {
        portText = text.filter(Char::isDigit).take(PORT_DIGITS)
        portText.toIntOrNull()?.takeIf(ProxySettings::isValidPort)?.let { settings.port = it }
    }

    private fun toggle(state: ProxyState) {
        stoppedByUser = state is ProxyState.Running
        if (stoppedByUser) ProxyService.stop(this) else start()
    }

    private fun start() {
        when {
            !ProxySettings.isValidPort(portText.toIntOrNull()) -> Unit
            hasNotificationPermission() -> ProxyService.start(this)
            else -> notificationPermission.launch(Manifest.permission.POST_NOTIFICATIONS)
        }
    }

    private fun hasNotificationPermission(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED

    private companion object {
        const val PORT_DIGITS = 5
        const val REFRESH_MILLIS = 2_000L
        const val KEY_STOPPED_BY_USER = "stopped_by_user"
    }
}
