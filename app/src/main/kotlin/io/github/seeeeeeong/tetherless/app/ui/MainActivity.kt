package io.github.seeeeeeong.tetherless.app.ui

import android.Manifest
import android.content.pm.PackageManager
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.core.content.ContextCompat
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import io.github.seeeeeeong.tetherless.app.proxy.ProxyService
import io.github.seeeeeeong.tetherless.app.proxy.ProxyState
import io.github.seeeeeeong.tetherless.app.proxy.ProxyStateStore
import io.github.seeeeeeong.tetherless.app.settings.ProxySettings
import io.github.seeeeeeong.tetherless.app.system.BatteryOptimization

class MainActivity : ComponentActivity() {
    private val settings by lazy { ProxySettings(this) }
    private var batteryExempt by mutableStateOf(true)
    private var portText by mutableStateOf("")

    private val notificationPermission =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { ProxyService.start(this) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        portText = settings.port.toString()
        enableEdgeToEdge()
        setContent {
            val proxy by ProxyStateStore.state.collectAsStateWithLifecycle()
            TetherlessTheme {
                ProxyScreen(
                    state = ProxyScreenState(proxy, batteryExempt, portText),
                    actions =
                        ProxyScreenActions(
                            onToggle = { toggle(proxy) },
                            onPortChange = ::changePort,
                            onRequestBatteryExemption = { BatteryOptimization.requestExemption(this) },
                        ),
                )
            }
        }
    }

    override fun onResume() {
        super.onResume()
        batteryExempt = BatteryOptimization.isExempt(this)
    }

    private fun changePort(text: String) {
        portText = text.filter(Char::isDigit).take(PORT_DIGITS)
        portText.toIntOrNull()?.takeIf(ProxySettings::isValidPort)?.let { settings.port = it }
    }

    private fun toggle(state: ProxyState) {
        when {
            state is ProxyState.Running -> ProxyService.stop(this)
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
    }
}
