package io.github.seeeeeeong.tetherless.app.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material3.FilledTonalIconButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import io.github.seeeeeeong.tetherless.app.R
import io.github.seeeeeeong.tetherless.app.network.LocalAddress
import io.github.seeeeeeong.tetherless.app.proxy.ProxyState

class ProxyScreenState(
    val proxy: ProxyState,
    val batteryExempt: Boolean,
    val portText: String,
    val hotspotAddresses: List<LocalAddress>,
) {
    val running: Boolean get() = proxy is ProxyState.Running
    val hotspotOn: Boolean get() = hotspotAddresses.isNotEmpty()
    val cellular: Boolean get() = (proxy as? ProxyState.Running)?.cellular == true
}

class ProxyScreenActions(
    val onToggle: () -> Unit,
    val onPortChange: (String) -> Unit,
    val onRequestBatteryExemption: () -> Unit,
    val onOpenHotspotSettings: () -> Unit,
)

@Composable
fun ProxyScreen(
    state: ProxyScreenState,
    actions: ProxyScreenActions,
) {
    var settingsOpen by rememberSaveable { mutableStateOf(false) }
    Surface(modifier = Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Column(
            modifier = Modifier.safeDrawingPadding().padding(horizontal = 24.dp, vertical = 28.dp),
            verticalArrangement = Arrangement.spacedBy(28.dp),
        ) {
            Header(onOpenSettings = { settingsOpen = true })
            PowerSection(state, actions)
            StatusChips(state, actions.onRequestBatteryExemption)
            ComputerCommand()
        }
    }
    if (settingsOpen) SettingsSheet(state, actions, onDismiss = { settingsOpen = false })
}

@Composable
private fun Header(onOpenSettings: () -> Unit) {
    Row(modifier = Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(
            stringResource(R.string.app_name),
            style = MaterialTheme.typography.titleLarge,
            fontWeight = FontWeight.Bold,
            modifier = Modifier.weight(1f),
        )
        FilledTonalIconButton(onClick = onOpenSettings, modifier = Modifier.size(44.dp)) {
            Icon(Icons.Filled.Settings, contentDescription = stringResource(R.string.settings_title))
        }
    }
}

@Composable
private fun ColumnScope.PowerSection(
    state: ProxyScreenState,
    actions: ProxyScreenActions,
) {
    Column(
        modifier = Modifier.weight(1f).fillMaxWidth(),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(24.dp, Alignment.CenterVertically),
    ) {
        PowerRing(running = state.running, onClick = actions.onToggle)
        Caption(state)
        if (!state.hotspotOn) {
            OutlinedButton(onClick = actions.onOpenHotspotSettings) {
                Text(stringResource(R.string.action_open_hotspot))
            }
        }
    }
}

@Composable
private fun Caption(state: ProxyScreenState) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(
            captionText(state),
            style = MaterialTheme.typography.bodyLarge,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
            textAlign = TextAlign.Center,
        )
        val address = state.hotspotAddresses.firstOrNull()?.address
        if (state.running && address != null) {
            Text(
                "$address : ${state.portText}",
                style = MaterialTheme.typography.bodyLarge,
                fontFamily = FontFamily.Monospace,
            )
        }
    }
}

@Composable
private fun captionText(state: ProxyScreenState): String =
    when {
        state.proxy is ProxyState.Failed -> stringResource(R.string.status_failed, state.proxy.reason)
        !state.running -> stringResource(R.string.caption_stopped)
        !state.hotspotOn -> stringResource(R.string.caption_no_hotspot)
        else -> stringResource(R.string.caption_running)
    }
