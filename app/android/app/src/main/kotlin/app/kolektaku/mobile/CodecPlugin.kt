package app.kolektaku.mobile

import android.content.Context
import android.media.MediaCodecInfo
import android.media.MediaCodecList
import android.net.ConnectivityManager
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class CodecPlugin(
    private val context: Context,
    channel: MethodChannel,
) : MethodChannel.MethodCallHandler {
    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "decoders" -> result.success(decoders())
            "metered" -> result.success(metered())
            else -> result.notImplemented()
        }
    }

    private fun decoders(): Map<String, Boolean> {
        val decoders = runCatching {
            MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos.filter { !it.isEncoder }
        }.getOrDefault(emptyList())
        fun supports(type: String) = decoders.any { info ->
            info.supportedTypes.any { it.equals(type, ignoreCase = true) }
        }
        val tenBit = decoders.any { info ->
            info.supportedTypes.any { it.equals("video/hevc", ignoreCase = true) } &&
                runCatching {
                    info.getCapabilitiesForType("video/hevc").profileLevels.any {
                        it.profile == MediaCodecInfo.CodecProfileLevel.HEVCProfileMain10
                    }
                }.getOrDefault(false)
        }
        return mapOf(
            "h264" to supports("video/avc"),
            "hevc" to supports("video/hevc"),
            "hevcTenBit" to tenBit,
            "av1" to supports("video/av01"),
        )
    }

    private fun metered(): Boolean {
        val manager = context.getSystemService(ConnectivityManager::class.java) ?: return true
        return manager.isActiveNetworkMetered
    }

    companion object {
        const val CHANNEL_NAME = "app.kolektaku.mobile/device"
    }
}
