package io.hapticlabs.flutter_player

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import io.hapticlabs.engine.PlaybackStart

/**
 * Stands in for the plugin's video views in apps that don't include them, which they do with
 * `hapticlabs_player.video=true` (see `src/video`).
 */
internal object Video {
    /** Registers a factory of video views that tells how to include them */
    fun register(binding: FlutterPlugin.FlutterPluginBinding) {
        binding.platformViewRegistry.registerViewFactory(VIDEO_VIEW_TYPE, MissingVideoViewFactory)
    }

    /** Plays nothing along, as there are no video views */
    @Suppress("UNUSED_PARAMETER")
    fun playAlong(start: PlaybackStart): () -> Unit = {}
}

/** Fails to make video views, telling Dart how to include them. */
private object MissingVideoViewFactory : PlatformViewFactory(null) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        throw IllegalStateException(
            "HapticVideoView needs hapticlabs_player.video=true in android/gradle.properties"
        )
}
