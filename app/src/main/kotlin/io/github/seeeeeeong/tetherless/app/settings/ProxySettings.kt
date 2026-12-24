package io.github.seeeeeeong.tetherless.app.settings

import android.content.Context
import java.util.UUID

class ProxySettings(context: Context) {
    private val preferences = context.getSharedPreferences(FILE_NAME, Context.MODE_PRIVATE)

    var port: Int
        get() = preferences.getInt(KEY_PORT, DEFAULT_PORT)
        set(value) {
            require(isValidPort(value)) { "Port must be between $MIN_PORT and $MAX_PORT" }
            preferences.edit().putInt(KEY_PORT, value).apply()
        }

    val phoneId: String
        get() = preferences.getString(KEY_PHONE_ID, null) ?: createPhoneId()

    private fun createPhoneId(): String =
        UUID.randomUUID().toString().also { preferences.edit().putString(KEY_PHONE_ID, it).apply() }

    companion object {
        const val DEFAULT_PORT = 1080
        const val MIN_PORT = 1024
        const val MAX_PORT = 65_534
        private const val FILE_NAME = "proxy"
        private const val KEY_PORT = "port"
        private const val KEY_PHONE_ID = "phone_id"

        fun isValidPort(value: Int?): Boolean = value != null && value in MIN_PORT..MAX_PORT
    }
}
