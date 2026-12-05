package io.github.seeeeeeong.tetherless.app.network

import android.os.SystemClock
import io.github.seeeeeeong.tetherless.socks.domain.Ipv4Subnet
import io.github.seeeeeeong.tetherless.socks.server.ClientPolicy
import java.net.Inet4Address
import java.net.InetAddress

object HotspotClientPolicy : ClientPolicy {
    private const val REFRESH_MILLIS = 5_000L

    @Volatile
    private var snapshot = Snapshot(takenAt = Long.MIN_VALUE, subnets = emptyList())

    override fun allows(address: InetAddress): Boolean {
        val subnets = currentSubnets()
        return if (subnets.isEmpty()) {
            ClientPolicy.PRIVATE_IPV4.allows(address)
        } else {
            subnets.any { it.contains(address) }
        }
    }

    private fun currentSubnets(): List<Ipv4Subnet> {
        val now = SystemClock.elapsedRealtime()
        val current = snapshot
        if (now - current.takenAt < REFRESH_MILLIS) return current.subnets
        return Snapshot(now, lanSubnets()).also { snapshot = it }.subnets
    }

    private fun lanSubnets(): List<Ipv4Subnet> =
        LocalInterfaces.lan()
            .flatMap { it.interfaceAddresses }
            .mapNotNull { entry ->
                (entry.address as? Inet4Address)?.let { Ipv4Subnet(it, entry.networkPrefixLength.toInt()) }
            }

    private class Snapshot(val takenAt: Long, val subnets: List<Ipv4Subnet>)
}
