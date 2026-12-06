package io.github.seeeeeeong.tetherless.app.ui

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import io.github.seeeeeeong.tetherless.app.R

private const val HALO_ALPHA = 0.12f
private const val ICON_STROKE_RATIO = 1f / 12
private const val ICON_ARC_INSET_RATIO = 0.17f
private const val ICON_ARC_START = -60f
private const val ICON_ARC_SWEEP = 300f
private const val ICON_LINE_TOP_RATIO = 0.1f
private const val ICON_LINE_BOTTOM_RATIO = 0.46f

private class RingStyle(val accent: Color, val fill: Color, val border: Color, val halo: Color)

@Composable
fun PowerRing(running: Boolean, onClick: () -> Unit) {
    val style = ringStyle(running)
    val label = stringResource(if (running) R.string.ring_on else R.string.ring_off)
    Box(modifier = Modifier.border(14.dp, style.halo, CircleShape).padding(14.dp)) {
        Surface(
            onClick = onClick,
            shape = CircleShape,
            color = style.fill,
            contentColor = style.accent,
            border = BorderStroke(10.dp, style.border),
            modifier = Modifier.size(232.dp).semantics { stateDescription = label },
        ) {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(10.dp, Alignment.CenterVertically),
            ) {
                PowerIcon(style.accent)
                Text(label, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
private fun ringStyle(running: Boolean): RingStyle {
    val colors = MaterialTheme.colorScheme
    return if (running) {
        RingStyle(colors.primary, colors.primaryContainer, colors.primary, colors.primary.copy(alpha = HALO_ALPHA))
    } else {
        RingStyle(colors.onSurfaceVariant, colors.surfaceVariant, colors.outline, Color.Transparent)
    }
}

@Composable
private fun PowerIcon(color: Color) {
    Canvas(modifier = Modifier.size(56.dp)) {
        val stroke = Stroke(width = size.width * ICON_STROKE_RATIO, cap = StrokeCap.Round)
        val inset = size.width * ICON_ARC_INSET_RATIO
        drawArc(
            color = color,
            startAngle = ICON_ARC_START,
            sweepAngle = ICON_ARC_SWEEP,
            useCenter = false,
            topLeft = Offset(inset, inset),
            size = Size(size.width - 2 * inset, size.height - 2 * inset),
            style = stroke,
        )
        drawLine(
            color = color,
            start = Offset(center.x, size.height * ICON_LINE_TOP_RATIO),
            end = Offset(center.x, size.height * ICON_LINE_BOTTOM_RATIO),
            strokeWidth = stroke.width,
            cap = StrokeCap.Round,
        )
    }
}
