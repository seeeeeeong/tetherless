package io.github.seeeeeeong.tetherless.app.network

import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import io.github.seeeeeeong.tetherless.socks.domain.OutboundNetwork
import java.net.DatagramSocket
import java.net.InetAddress
import java.net.Socket

class CellularNetwork(
    private val connectivity: ConnectivityManager,
    private val onBoundChange: (Boolean) -> Unit = {},
) : OutboundNetwork {
    @Volatile
    private var network: Network? = null

    val isBound: Boolean get() = network != null

    private val callback =
        object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(available: Network) {
                network = available
                onBoundChange(true)
            }

            override fun onLost(lost: Network) {
                if (network == lost) {
                    network = null
                    onBoundChange(false)
                }
            }
        }

    fun start() {
        val request =
            NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_CELLULAR)
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .build()
        connectivity.requestNetwork(request, callback)
    }

    fun stop() {
        runCatching { connectivity.unregisterNetworkCallback(callback) }
        network = null
    }

    override fun resolve(host: String): InetAddress = network?.getByName(host) ?: InetAddress.getByName(host)

    override fun bind(socket: Socket) {
        network?.let { runCatching { it.bindSocket(socket) } }
    }

    override fun bind(socket: DatagramSocket) {
        network?.let { runCatching { it.bindSocket(socket) } }
    }
}
