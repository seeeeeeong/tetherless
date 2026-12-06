package io.github.seeeeeeong.tetherless.app.ui

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val Ink = Color(0xFF0E1113)
private val Panel = Color(0xFF151A1D)
private val Line = Color(0xFF23292E)
private val Text = Color(0xFFE8ECEF)
private val Muted = Color(0xFFAAB4BB)
private val Accent = Color(0xFF34C38F)
private val AccentFill = Color(0xFF0F2A20)
private val Warning = Color(0xFFF0B44C)

private val colors =
    darkColorScheme(
        primary = Accent,
        onPrimary = Ink,
        primaryContainer = AccentFill,
        onPrimaryContainer = Accent,
        secondaryContainer = Line,
        onSecondaryContainer = Text,
        tertiary = Warning,
        background = Ink,
        onBackground = Text,
        surface = Ink,
        onSurface = Text,
        surfaceVariant = Panel,
        onSurfaceVariant = Muted,
        surfaceContainerLow = Panel,
        surfaceContainer = Panel,
        outline = Color(0xFF2C3439),
        outlineVariant = Line,
    )

@Composable
fun TetherlessTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = colors, content = content)
}
