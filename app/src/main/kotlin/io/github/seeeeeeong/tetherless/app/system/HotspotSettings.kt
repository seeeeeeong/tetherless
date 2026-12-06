package io.github.seeeeeeong.tetherless.app.system

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.provider.Settings

object HotspotSettings {
    private const val SETTINGS_PACKAGE = "com.android.settings"
    private const val TETHER_ACTION = "android.settings.TETHER_SETTINGS"

    private val candidates =
        listOf(
            Intent(TETHER_ACTION),
            settingsScreen("Settings\$TetherSettingsActivity"),
            settingsScreen("TetherSettings"),
            Intent(Settings.ACTION_WIRELESS_SETTINGS),
        )

    private fun settingsScreen(name: String): Intent =
        Intent().setComponent(ComponentName(SETTINGS_PACKAGE, "$SETTINGS_PACKAGE.$name"))

    fun open(context: Context) {
        candidates.firstOrNull { intent -> runCatching { context.startActivity(intent) }.isSuccess }
    }
}
