package io.hapticlabs.flutter_player

import io.hapticlabs.engine.HapticMetadata
import java.net.URI
import kotlin.math.roundToLong
import kotlin.time.DurationUnit

/**
 * What the Dart side sends the haptics engine's players over the method channel, and what it reads
 * back. Pure, so that it's tested on the JVM.
 */

/** The formats the engine's players play, by the names the Dart side sends. */
enum class HapticFormat(val channelName: String) {
    AHAP("ahap"),
    XML("xml");

    companion object {
        /** @throws IllegalArgumentException if [name] names no format */
        fun named(name: Any?): HapticFormat =
            entries.firstOrNull { it.channelName == name }
                ?: throw IllegalArgumentException("Unknown format: $name")
    }
}

/**
 * Finds the files the Dart side names, which may be Flutter assets: it sends each `path` with the
 * `assetKey` that Flutter stores an asset of that name under.
 *
 * @param isAsset Whether the app's assets have a file at a path
 * @param flutterAssetPath The path in the app's assets of the Flutter asset with a key
 */
class FileFinder(
    private val isAsset: (path: String) -> Boolean,
    private val flutterAssetPath: (assetKey: String) -> String
) {
    /**
     * @param arguments A map with the `path` the Dart side names a file by: an absolute path in the
     * filesystem, a URL, a path in the app's assets or the name of a Flutter asset
     * @return The path the players read the file from: `path`, or that of the Flutter asset where
     * the app's assets have no file at `path`, so that apps keep playing the files they played
     * before the plugin read Flutter assets
     * @throws IllegalArgumentException if [arguments] isn't a map with a `path`
     */
    fun pathOf(arguments: Any?): String {
        val map = mapOf(arguments)
        val path = stringOf(map, "path")
        val assetKey = map["assetKey"] as? String
        if (assetKey == null || path.startsWith("/") || path.contains("://") || isAsset(path)) {
            return path
        }
        return flutterAssetPath(assetKey).takeIf(isAsset) ?: path
    }
}

/**
 * The arguments of `preload`, `unload` and `getMetadata`: a file of a format, where [FileFinder]
 * found it, and the haptic support level to load it for, or null for the device's, which the Dart
 * side sends as -1 or not at all.
 */
data class LoadRequest(val format: HapticFormat, val path: String, val hapticSupportLevel: Int?) {
    companion object {
        /** @throws IllegalArgumentException if [arguments] isn't a map of the arguments */
        fun of(arguments: Any?, files: FileFinder): LoadRequest {
            val map = mapOf(arguments)
            return LoadRequest(HapticFormat.named(map["format"]), files.pathOf(map), levelOf(map))
        }
    }
}

/**
 * The arguments of `play`: a [LoadRequest] with the id the Dart side gave the playback for
 * `abortPlayback`, the options as the engine's players take them: the seek in milliseconds, which
 * the Dart side sends in seconds, and the video view that plays along, by the id of its platform
 * view, -1 for none, and whether the file and its video loop.
 */
data class PlaybackRequest(
    val playbackId: Int,
    val load: LoadRequest,
    val seekMillis: Long,
    val amplitudeScale: Double,
    val frequencyOffset: Double,
    val durationScale: Double,
    val accuratePulses: Boolean,
    val audioVolume: Double,
    val videoViewId: Int,
    val loop: Boolean
) {
    companion object {
        /** @throws IllegalArgumentException if [arguments] isn't a map of the arguments */
        fun of(arguments: Any?, files: FileFinder): PlaybackRequest {
            val map = mapOf(arguments)
            return PlaybackRequest(
                playbackId = numberOf(map, "playbackId").toInt(),
                load = LoadRequest.of(arguments, files),
                seekMillis = seekMillisOf(map),
                amplitudeScale = numberOf(map, "amplitudeScale").toDouble(),
                frequencyOffset = numberOf(map, "frequencyOffset").toDouble(),
                durationScale = numberOf(map, "durationScale").toDouble(),
                accuratePulses = map["accuratePulses"] == true,
                audioVolume = numberOf(map, "audioVolume").toDouble(),
                videoViewId = (map["videoViewId"] as? Number)?.toInt() ?: -1,
                loop = map["loop"] == true
            )
        }
    }
}

/**
 * The arguments of `playVideo`: the id the Dart side gave the playback for `abortPlayback`, the
 * video view that plays by itself, by the id of its platform view, where it starts in
 * milliseconds, which the Dart side sends in seconds, and whether it loops.
 */
data class VideoRequest(
    val playbackId: Int,
    val videoViewId: Int,
    val seekMillis: Long,
    val loop: Boolean
) {
    companion object {
        /** @throws IllegalArgumentException if [arguments] isn't a map of the arguments */
        fun of(arguments: Any?): VideoRequest {
            val map = mapOf(arguments)
            return VideoRequest(
                playbackId = numberOf(map, "playbackId").toInt(),
                videoViewId = numberOf(map, "videoViewId").toInt(),
                seekMillis = seekMillisOf(map),
                loop = map["loop"] == true
            )
        }
    }
}

/**
 * @return [metadata] as the Dart side reads it: its duration in seconds, or -1 if it's infinite
 */
fun channelMapOf(metadata: HapticMetadata): Map<String, Any> = mapOf(
    "mediaPaths" to metadata.mediaPaths,
    "duration" to if (metadata.duration.isInfinite()) -1.0 else metadata.duration.toDouble(DurationUnit.SECONDS),
    "referencesAudio" to metadata.referencesAudio,
    "referencesVideo" to metadata.referencesVideo
)

/** The type of the platform views that show videos, which Dart creates */
const val VIDEO_VIEW_TYPE = "hapticlabs_player/video_view"

/** @return The name of the channel of the video view [viewId] */
fun videoViewChannelName(viewId: Int) = "hapticlabs_player/video_view_$viewId"

/**
 * @param source A video where [FileFinder] found it: an http(s) URL, a file URI, an absolute path
 * in the filesystem or a path in the app's assets
 * @return [source] as the engine's video view reads it, with paths in the app's assets as `asset:`
 * URIs, which Media3 reads from the assets
 */
fun videoSourceOf(source: String): String =
    if (source.startsWith("/") || source.contains("://")) {
        source
    } else {
        URI("asset", "", "/$source", null, null).toString()
    }

private fun mapOf(arguments: Any?): Map<*, *> =
    arguments as? Map<*, *> ?: throw IllegalArgumentException("Expected a map of arguments, got $arguments")

private fun stringOf(map: Map<*, *>, key: String): String =
    map[key] as? String ?: throw IllegalArgumentException("Expected a string for $key, got ${map[key]}")

private fun numberOf(map: Map<*, *>, key: String): Number =
    map[key] as? Number ?: throw IllegalArgumentException("Expected a number for $key, got ${map[key]}")

/** @return The `seek` of [map], which the Dart side sends in seconds, in milliseconds */
private fun seekMillisOf(map: Map<*, *>): Long = (numberOf(map, "seek").toDouble() * 1000).roundToLong()

/** @return The haptic support level of [map], or null for the device's: -1, or none */
private fun levelOf(map: Map<*, *>): Int? {
    val level = (map["hapticSupportLevel"] as? Number)?.toInt() ?: return null
    return if (level < 0) null else level
}
