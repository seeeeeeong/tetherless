package io.github.seeeeeeong.tetherless.app.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import io.github.seeeeeeong.tetherless.app.R
import io.github.seeeeeeong.tetherless.app.settings.ProxySettings

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsSheet(
    state: ProxyScreenState,
    actions: ProxyScreenActions,
    onDismiss: () -> Unit,
) {
    ModalBottomSheet(onDismissRequest = onDismiss, containerColor = MaterialTheme.colorScheme.surfaceVariant) {
        Column(
            modifier = Modifier.padding(start = 24.dp, end = 24.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(18.dp),
        ) {
            Text(
                stringResource(R.string.settings_title),
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.Bold,
            )
            PortField(text = state.portText, running = state.running, onChange = actions.onPortChange)
            if (!state.batteryExempt) BatteryExemption(actions.onRequestBatteryExemption)
            Text(
                stringResource(R.string.hotspot_tip),
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Button(onClick = onDismiss, modifier = Modifier.fillMaxWidth()) {
                Text(stringResource(R.string.action_done))
            }
        }
    }
}

@Composable
private fun PortField(text: String, running: Boolean, onChange: (String) -> Unit) {
    val valid = ProxySettings.isValidPort(text.toIntOrNull())
    OutlinedTextField(
        value = text,
        onValueChange = onChange,
        enabled = !running,
        singleLine = true,
        isError = !valid,
        label = { Text(stringResource(R.string.port_label)) },
        supportingText = {
            when {
                !valid -> Text(stringResource(R.string.port_invalid, ProxySettings.MIN_PORT, ProxySettings.MAX_PORT))
                running -> Text(stringResource(R.string.port_locked))
            }
        },
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
        modifier = Modifier.fillMaxWidth(),
    )
}

@Composable
private fun BatteryExemption(onRequest: () -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        OutlinedButton(onClick = onRequest, modifier = Modifier.fillMaxWidth()) {
            Text(stringResource(R.string.battery_exemption), color = MaterialTheme.colorScheme.tertiary)
        }
        Text(
            stringResource(R.string.battery_exemption_hint),
            style = MaterialTheme.typography.bodySmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}
