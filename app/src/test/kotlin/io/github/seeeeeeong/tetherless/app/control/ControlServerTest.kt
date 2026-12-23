package io.github.seeeeeeong.tetherless.app.control

import io.github.seeeeeeong.tetherless.socks.server.ClientPolicy
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.Socket
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

class ControlServerTest {
    private val stopped = CountDownLatch(1)

    private val handler =
        object : ControlHandler {
            override fun status() = "running 1080 2"

            override fun id() = PHONE_ID

            override fun stop() = stopped.countDown()
        }

    private fun server(policy: ClientPolicy = ClientPolicy.ANY) =
        ControlServer(InetSocketAddress(InetAddress.getLoopbackAddress(), 0), policy, handler)
            .also(ControlServer::start)

    private fun send(port: Int, line: String): String? =
        Socket(InetAddress.getLoopbackAddress(), port).use { socket ->
            socket.soTimeout = 2_000
            socket.getOutputStream().write("$line\n".toByteArray())
            socket.getInputStream().bufferedReader().readLine()
        }

    @Test
    fun `answers status with the handler report`() {
        server().use { assertEquals("running 1080 2", send(it.port, "status")) }
    }

    @Test
    fun `identifies the phone`() {
        server().use { assertEquals(PHONE_ID, send(it.port, "id")) }
    }

    @Test
    fun `acknowledges stop before stopping`() {
        server().use {
            assertEquals(ControlServer.STOPPING, send(it.port, " STOP "))
            assertTrue(stopped.await(2, TimeUnit.SECONDS))
        }
    }

    @Test
    fun `rejects unknown commands`() {
        server().use { assertEquals(ControlServer.UNKNOWN, send(it.port, "reboot")) }
    }

    @Test
    fun `closes clients the policy refuses`() {
        server(ClientPolicy { false }).use { server ->
            assertNull(runCatching { send(server.port, "status") }.getOrNull())
        }
    }

    private companion object {
        const val PHONE_ID = "00000000-0000-4000-8000-000000000001"
    }
}
