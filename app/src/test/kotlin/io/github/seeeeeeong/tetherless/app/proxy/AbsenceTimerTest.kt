package io.github.seeeeeeong.tetherless.app.proxy

import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class AbsenceTimerTest {
    private val timer = AbsenceTimer(limitMillis = 1_000)

    @Test
    fun `counts absence from the first observation`() {
        assertFalse(timer.expired(present = false, now = 5_000))
        assertFalse(timer.expired(present = false, now = 5_999))
        assertTrue(timer.expired(present = false, now = 6_000))
    }

    @Test
    fun `restarts the count whenever the thing is seen again`() {
        timer.expired(present = false, now = 0)
        timer.expired(present = true, now = 900)

        assertFalse(timer.expired(present = false, now = 1_800))
        assertTrue(timer.expired(present = false, now = 1_900))
    }

    @Test
    fun `never expires while present`() {
        assertFalse(timer.expired(present = true, now = 0))
        assertFalse(timer.expired(present = true, now = 10_000))
    }
}
