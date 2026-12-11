package io.hapticlabs.flutter_player

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import io.hapticlabs.engine.HapticPlayer
import io.hapticlabs.engine.PlaybackStart
import io.hapticlabs.engine.video.HapticVideoView
import io.hapticlabs.engine.video.playLooping

/**
 * The plugin's video views, in apps that include them with `hapticlabs_player.video=true`. Call it
 * from the main thread.
 */
internal object Video {
    /** The video views Dart shows, by the ids of their platform views */
    private val videoViews = HashMap<Int, HapticVideoView>()

    /** Registers the factory of the video views, which finds their sources with [files] */
    fun register(binding: FlutterPlugin.FlutterPluginBinding, files: FileFinder) {
        binding.platformViewRegistry.registerViewFactory(
            VIDEO_VIEW_TYPE,
            VideoViewFactory(binding.binaryMessenger, videoViews, files)
        )
    }

    /** Plays the video view [videoViewId], if it's shown, along with the playback that started at [start] */
    fun playAlong(videoViewId: Int, start: PlaybackStart) {
        videoViews[videoViewId]?.playAlong(start)
    }

    /**
     * Plays the file of [request] with [player] on repeat, with the video view of the request
     * playing along, if it's shown: each round lasts until both the playback and the video ended.
     *
     * @return What aborts the loop, which leaves the view where it is, or null if the view isn't
     * shown
     */
    fun playLooping(
        player: HapticPlayer,
        request: PlaybackRequest,
        startCallback: (PlaybackStart) -> Unit,
        completionCallback: () -> Unit
    ): (() -> Unit)? {
        val videoView = videoViews[request.videoViewId] ?: return null
        return player.playLooping(
            request.load.path,
            videoView,
            request.load.hapticSupportLevel,
            request.seekMillis,
            request.amplitudeScale,
            request.frequencyOffset,
            request.durationScale,
            request.accuratePulses,
            request.audioVolume,
            startCallback,
            completionCallback
        )
    }

    /** @return How long the video of the video view [videoViewId] lasts, in milliseconds, if known */
    fun durationMillis(videoViewId: Int): Long? = videoViews[videoViewId]?.durationMillis

    /** Stops the video view [videoViewId], if it's shown, where it is */
    fun pause(videoViewId: Int) {
        videoViews[videoViewId]?.pause()
    }

    /** Stops the video view [videoViewId], if it's shown, at its start */
    fun rewind(videoViewId: Int) {
        videoViews[videoViewId]?.rewind()
    }
}

/** Makes the video views Dart shows, which it creates with their source, as [files] reads it. */
private class VideoViewFactory(
    private val messenger: BinaryMessenger,
    private val videoViews: MutableMap<Int, HapticVideoView>,
    private val files: FileFinder
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    /** @throws IllegalArgumentException if [args] isn't the video's source */
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        VideoPlatformView(
            HapticVideoView(context),
            MethodChannel(messenger, videoViewChannelName(viewId)),
            viewId,
            videoViews,
            files,
            initialSource = files.pathOf(args)
        )
}

/**
 * Shows [view] in Dart, in [videoViews] by its [viewId] until it's disposed. Over [channel], Dart
 * sets its source, and learns when the video loaded or failed to load.
 */
private class VideoPlatformView(
    private val view: HapticVideoView,
    private val channel: MethodChannel,
    private val viewId: Int,
    private val videoViews: MutableMap<Int, HapticVideoView>,
    files: FileFinder,
    initialSource: String
) : PlatformView {
    init {
        view.source = videoSourceOf(initialSource)
        view.loadListener = object : HapticVideoView.LoadListener {
            override fun onLoaded() = channel.invokeMethod("onLoad", null)

            override fun onError(error: Exception) =
                channel.invokeMethod("onError", error.message ?: error.toString())
        }
        channel.setMethodCallHandler { call, result ->
            if (call.method != "setSource") {
                result.notImplemented()
            } else {
                try {
                    view.source = videoSourceOf(files.pathOf(call.arguments))
                    result.success(null)
                } catch (e: IllegalArgumentException) {
                    result.error("invalid_argument", e.message, null)
                }
            }
        }
        videoViews[viewId] = view
    }

    override fun getView() = view

    override fun dispose() {
        videoViews.remove(viewId)
        channel.setMethodCallHandler(null)
    }
}
