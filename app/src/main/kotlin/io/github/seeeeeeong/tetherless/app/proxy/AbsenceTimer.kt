package io.github.seeeeeeong.tetherless.app.proxy

class AbsenceTimer(private val limitMillis: Long) {
    private var lastSeen: Long? = null

    fun expired(present: Boolean, now: Long): Boolean {
        val seen = if (present) now else lastSeen ?: now
        lastSeen = seen
        return now - seen >= limitMillis
    }
}
