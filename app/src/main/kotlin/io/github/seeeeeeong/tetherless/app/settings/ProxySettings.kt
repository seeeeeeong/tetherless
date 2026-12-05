package io.github.seeeeeeong.tetherless.app.settings

import android.content.Context

class ProxySettings(context: Context) {
    private val preferences = context.getSharedPreferences(FILE_NAME, Context.MODE_PRIVATE)

    var port: Int
        get() = preferences.getInt(KEY_PORT, DEFAULT_PORT)
        set(value) {
            require(isValidPort(value)) { "Port must be between $MIN_PORT and $MAX_PORT" }
            preferences.edit().putInt(KEY_PORT, value).apply()
        }

    companion object {
        const val DEFAULT_PORT = 1080
        const val MIN_PORT = 1024
        const val MAX_PORT = 65_535
        private const val FILE_NAME = "proxy"
        private const val KEY_PORT = "port"

        fun isValidPort(value: Int?): Boolean = value != null && value in MIN_PORT..MAX_PORT
    }
}
