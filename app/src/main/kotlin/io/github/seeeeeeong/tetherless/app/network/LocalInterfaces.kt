package io.github.seeeeeeong.tetherless.app.network

import java.net.NetworkInterface

internal object LocalInterfaces {
    private val excludedPrefixes = listOf("lo", "rmnet", "v4-", "tun", "dummy", "ccmni", "clat")

    fun lan(): List<NetworkInterface> =
        runCatching { NetworkInterface.getNetworkInterfaces()?.toList().orEmpty() }
            .getOrDefault(emptyList())
            .filter { it.isUp && excludedPrefixes.none(it.name::startsWith) }
}
