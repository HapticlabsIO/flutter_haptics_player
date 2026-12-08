package io.hapticlabs.flutter_player

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import io.hapticlabs.engine.PlaybackStart
import io.hapticlabs.engine.video.HapticVideoView
import io.hapticlabs.engine.video.PlayAlongGroup

/**
 * The plugin's video views, in apps that include them with `hapticlabs_player.video=true`. Call it
 * from the main thread.
 */
internal object Video {
    /** The video views Dart shows, which play along with the playbacks started with `playsVideo` */
    private val videoViews = PlayAlongGroup()

    fun register(binding: FlutterPlugin.FlutterPluginBinding) {
        binding.platformViewRegistry.registerViewFactory(
            VIDEO_VIEW_TYPE,
            VideoViewFactory(binding.binaryMessenger, videoViews)
        )
    }

    /**
     * Plays the video views along with the playback that started at [start].
     *
     * @return What rewinds them once that playback ended
     */
    fun playAlong(start: PlaybackStart): () -> Unit = videoViews.playAlong(start)
}

/** Makes the video views Dart shows, which it creates with their source. */
private class VideoViewFactory(
    private val messenger: BinaryMessenger,
    private val videoViews: PlayAlongGroup
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val source = args as? String
            ?: throw IllegalArgumentException("Expected the video's source, got $args")
        return VideoPlatformView(
            HapticVideoView(context),
            MethodChannel(messenger, videoViewChannelName(viewId)),
            videoViews,
            source
        )
    }
}

/**
 * Shows [view] in Dart, in [videoViews] until it's disposed. Over [channel], Dart sets its
 * source, and learns when the video loaded or failed to load.
 */
private class VideoPlatformView(
    private val view: HapticVideoView,
    private val channel: MethodChannel,
    private val videoViews: PlayAlongGroup,
    source: String
) : PlatformView {
    init {
        view.source = videoSourceOf(source)
        view.loadListener = object : HapticVideoView.LoadListener {
            override fun onLoaded() = channel.invokeMethod("onLoad", null)

            override fun onError(error: Exception) =
                channel.invokeMethod("onError", error.message ?: error.toString())
        }
        channel.setMethodCallHandler { call, result ->
            val newSource = call.arguments as? String
            if (call.method != "setSource") {
                result.notImplemented()
            } else if (newSource == null) {
                result.error("invalid_argument", "Expected the video's source, got ${call.arguments}", null)
            } else {
                view.source = videoSourceOf(newSource)
                result.success(null)
            }
        }
        videoViews.add(view)
    }

    override fun getView() = view

    override fun dispose() {
        videoViews.remove(view)
        channel.setMethodCallHandler(null)
    }
}
