package io.github.seeeeeeong.tetherless.app.ui

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import io.github.seeeeeeong.tetherless.app.R

private const val COMPUTER_COMMAND = "tetherless auto"

private enum class Tone { GOOD, NEUTRAL, WARNING }

private class Chip(val label: String, val value: String, val tone: Tone, val onClick: (() -> Unit)? = null)

@Composable
fun StatusChips(state: ProxyScreenState, onRequestBatteryExemption: () -> Unit) {
    val chips =
        listOf(
            Chip(
                stringResource(R.string.chip_hotspot),
                stringResource(if (state.hotspotOn) R.string.value_on else R.string.value_off),
                if (state.hotspotOn) Tone.GOOD else Tone.WARNING,
            ),
            Chip(stringResource(R.string.chip_cellular), cellularValue(state), Tone.NEUTRAL),
            Chip(
                stringResource(R.string.chip_battery),
                stringResource(if (state.batteryExempt) R.string.value_allowed else R.string.value_limited),
                if (state.batteryExempt) Tone.NEUTRAL else Tone.WARNING,
                onRequestBatteryExemption.takeUnless { state.batteryExempt },
            ),
        )
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        chips.forEach { StatusChip(it, Modifier.weight(1f)) }
    }
}

@Composable
private fun cellularValue(state: ProxyScreenState): String =
    stringResource(
        when {
            !state.running -> R.string.value_off
            state.cellular -> R.string.value_connected
            else -> R.string.value_waiting
        },
    )

@Composable
private fun StatusChip(chip: Chip, modifier: Modifier) {
    val colors = MaterialTheme.colorScheme
    val valueColor =
        when (chip.tone) {
            Tone.GOOD -> colors.primary
            Tone.WARNING -> colors.tertiary
            Tone.NEUTRAL -> Color.Unspecified
        }
    Surface(
        onClick = chip.onClick ?: {},
        enabled = chip.onClick != null,
        shape = RoundedCornerShape(14.dp),
        color = colors.surfaceVariant,
        contentColor = colors.onSurface,
        border = BorderStroke(1.dp, colors.outlineVariant),
        modifier = modifier,
    ) {
        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(chip.label, style = MaterialTheme.typography.labelMedium, color = colors.onSurfaceVariant)
            Text(
                chip.value,
                style = MaterialTheme.typography.bodyMedium,
                fontWeight = FontWeight.Medium,
                color = valueColor,
            )
        }
    }
}

@Composable
fun ComputerCommand() {
    val clipboard = LocalClipboardManager.current
    var copied by remember { mutableStateOf(false) }
    val colors = MaterialTheme.colorScheme
    Surface(
        shape = RoundedCornerShape(16.dp),
        color = colors.surfaceVariant,
        border = BorderStroke(1.dp, colors.outlineVariant),
    ) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(start = 18.dp, end = 14.dp, top = 14.dp, bottom = 14.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(
                    stringResource(R.string.computer_command_label),
                    style = MaterialTheme.typography.labelMedium,
                    color = colors.onSurfaceVariant,
                )
                Text(COMPUTER_COMMAND, style = MaterialTheme.typography.bodyLarge, fontFamily = FontFamily.Monospace)
            }
            FilledTonalButton(onClick = {
                clipboard.setText(AnnotatedString(COMPUTER_COMMAND))
                copied = true
            }) {
                Text(stringResource(if (copied) R.string.action_copied else R.string.action_copy))
            }
        }
    }
}
