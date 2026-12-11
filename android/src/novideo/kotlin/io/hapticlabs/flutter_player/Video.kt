package io.hapticlabs.flutter_player

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import io.hapticlabs.engine.HapticPlayer
import io.hapticlabs.engine.PlaybackStart

/**
 * Stands in for the plugin's video views in apps that don't include them, which they do with
 * `hapticlabs_player.video=true` (see `src/video`), so there are none to play.
 */
@Suppress("UNUSED_PARAMETER")
internal object Video {
    /** Registers a factory of video views that tells how to include them */
    fun register(binding: FlutterPlugin.FlutterPluginBinding, files: FileFinder) {
        binding.platformViewRegistry.registerViewFactory(VIDEO_VIEW_TYPE, MissingVideoViewFactory)
    }

    fun playAlong(videoViewId: Int, start: PlaybackStart) {}

    fun playLooping(
        player: HapticPlayer,
        request: PlaybackRequest,
        startCallback: (PlaybackStart) -> Unit,
        completionCallback: () -> Unit
    ): (() -> Unit)? = null

    fun durationMillis(videoViewId: Int): Long? = null

    fun pause(videoViewId: Int) {}

    fun rewind(videoViewId: Int) {}
}

/** Fails to make video views, telling Dart how to include them. */
private object MissingVideoViewFactory : PlatformViewFactory(null) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        throw IllegalStateException(
            "HapticVideoView needs hapticlabs_player.video=true in android/gradle.properties"
        )
}
