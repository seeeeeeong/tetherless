package io.github.seeeeeeong.tetherless.app.network

import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import java.util.concurrent.ConcurrentHashMap

class HotspotMonitor(private val connectivity: ConnectivityManager) {
    private val stations = ConcurrentHashMap<Network, String>()

    private val callback =
        object : ConnectivityManager.NetworkCallback() {
            override fun onLinkPropertiesChanged(network: Network, properties: LinkProperties) {
                properties.interfaceName?.let { stations[network] = it }
            }

            override fun onLost(network: Network) {
                stations.remove(network)
            }
        }

    fun start() {
        val request =
            NetworkRequest.Builder()
                .clearCapabilities()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                .build()
        connectivity.registerNetworkCallback(request, callback)
    }

    fun stop() {
        runCatching { connectivity.unregisterNetworkCallback(callback) }
        stations.clear()
    }

    fun addresses(): List<LocalAddress> {
        val stationInterfaces = stations.values.toSet()
        return LocalAddresses.current().filterNot { it.interfaceName in stationInterfaces }
    }

    fun isOn(): Boolean = addresses().isNotEmpty()
}
