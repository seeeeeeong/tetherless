package io.github.seeeeeeong.tetherless.app.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import io.github.seeeeeeong.tetherless.app.R
import io.github.seeeeeeong.tetherless.app.network.LocalAddress
import io.github.seeeeeeong.tetherless.app.network.LocalAddresses
import io.github.seeeeeeong.tetherless.app.proxy.ProxyState
import kotlinx.coroutines.delay

private const val ADDRESS_REFRESH_MILLIS = 3_000L

class ProxyScreenActions(
    val onToggle: () -> Unit,
    val onRequestBatteryExemption: () -> Unit,
)

@Composable
fun ProxyScreen(
    state: ProxyState,
    batteryExempt: Boolean,
    actions: ProxyScreenActions,
) {
    Surface(modifier = Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Column(
            modifier = Modifier.safeDrawingPadding().padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(24.dp),
        ) {
            Text(stringResource(R.string.app_name), style = MaterialTheme.typography.headlineMedium)
            Text(statusText(state), style = MaterialTheme.typography.titleMedium)
            ToggleButton(running = state is ProxyState.Running, onToggle = actions.onToggle)
            AddressList(rememberLocalAddresses())
            Text(stringResource(R.string.guide), style = MaterialTheme.typography.bodyMedium)
            if (!batteryExempt) BatteryExemption(actions.onRequestBatteryExemption)
        }
    }
}

@Composable
private fun statusText(state: ProxyState): String =
    when (state) {
        ProxyState.Stopped -> stringResource(R.string.status_stopped)
        is ProxyState.Running -> stringResource(R.string.status_running, state.port)
        is ProxyState.Failed -> stringResource(R.string.status_failed, state.reason)
    }

@Composable
private fun ToggleButton(running: Boolean, onToggle: () -> Unit) {
    val colors =
        if (running) {
            ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error)
        } else {
            ButtonDefaults.buttonColors()
        }
    Button(onClick = onToggle, shape = CircleShape, colors = colors, modifier = Modifier.size(168.dp)) {
        Text(
            stringResource(if (running) R.string.action_stop else R.string.action_start),
            style = MaterialTheme.typography.headlineSmall,
        )
    }
}

@Composable
private fun AddressList(addresses: List<LocalAddress>) {
    Column(modifier = Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(stringResource(R.string.addresses_title), style = MaterialTheme.typography.labelLarge)
        if (addresses.isEmpty()) {
            Text(stringResource(R.string.addresses_empty), style = MaterialTheme.typography.bodyMedium)
        }
        addresses.forEach { AddressRow(it) }
    }
}

@Composable
private fun AddressRow(address: LocalAddress) {
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(address.interfaceName, style = MaterialTheme.typography.bodyMedium)
        Text(address.address, style = MaterialTheme.typography.bodyMedium, fontFamily = FontFamily.Monospace)
    }
}

@Composable
private fun BatteryExemption(onRequest: () -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        OutlinedButton(onClick = onRequest) { Text(stringResource(R.string.battery_exemption)) }
        Spacer(Modifier.height(4.dp))
        Text(stringResource(R.string.battery_exemption_hint), style = MaterialTheme.typography.bodySmall)
    }
}

@Composable
private fun rememberLocalAddresses(): List<LocalAddress> {
    val addresses by produceState(initialValue = LocalAddresses.current()) {
        while (true) {
            delay(ADDRESS_REFRESH_MILLIS)
            value = LocalAddresses.current()
        }
    }
    return addresses
}
