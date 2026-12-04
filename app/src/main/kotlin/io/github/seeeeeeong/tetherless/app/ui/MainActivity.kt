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
import io.github.seeeeeeong.tetherless.app.system.BatteryOptimization

class MainActivity : ComponentActivity() {
    private var batteryExempt by mutableStateOf(true)

    private val notificationPermission =
        registerForActivityResult(ActivityResultContracts.RequestPermission()) { ProxyService.start(this) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val state by ProxyStateStore.state.collectAsStateWithLifecycle()
            TetherlessTheme {
                ProxyScreen(
                    state = state,
                    batteryExempt = batteryExempt,
                    actions =
                        ProxyScreenActions(
                            onToggle = { toggle(state) },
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

    private fun toggle(state: ProxyState) {
        when {
            state is ProxyState.Running -> ProxyService.stop(this)
            hasNotificationPermission() -> ProxyService.start(this)
            else -> notificationPermission.launch(Manifest.permission.POST_NOTIFICATIONS)
        }
    }

    private fun hasNotificationPermission(): Boolean =
        ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
}
