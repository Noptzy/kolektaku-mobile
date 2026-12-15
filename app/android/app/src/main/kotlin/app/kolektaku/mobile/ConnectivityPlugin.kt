package app.kolektaku.mobile

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

class ConnectivityPlugin(
    context: Context,
    channel: EventChannel,
) : EventChannel.StreamHandler {
    private val manager = context.getSystemService(ConnectivityManager::class.java)
    private val main = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private var callback: ConnectivityManager.NetworkCallback? = null

    init {
        channel.setStreamHandler(this)
    }

    private fun online(): Boolean {
        val network = manager?.activeNetwork ?: return false
        val capabilities = manager.getNetworkCapabilities(network) ?: return false
        return capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
    }

    private fun send() {
        main.post { sink?.success(online()) }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        send()
        val watcher = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = send()

            override fun onLost(network: Network) = send()

            override fun onCapabilitiesChanged(
                network: Network,
                capabilities: NetworkCapabilities,
            ) = send()
        }
        callback = watcher
        runCatching { manager?.registerDefaultNetworkCallback(watcher) }
    }

    override fun onCancel(arguments: Any?) {
        release()
    }

    fun release() {
        callback?.let { runCatching { manager?.unregisterNetworkCallback(it) } }
        callback = null
        sink = null
    }

    companion object {
        const val CHANNEL_NAME = "app.kolektaku.mobile/connectivity"
    }
}
