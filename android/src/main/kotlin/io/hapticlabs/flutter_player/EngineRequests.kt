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
 * The arguments of `preload`, `unload` and `getMetadata`: a file of a format, and the haptic
 * support level to load it for, or null for the device's, which the Dart side sends as -1 or not at
 * all.
 */
data class LoadRequest(val format: HapticFormat, val path: String, val hapticSupportLevel: Int?) {
    companion object {
        /** @throws IllegalArgumentException if [arguments] isn't a map of the arguments */
        fun of(arguments: Any?): LoadRequest {
            val map = mapOf(arguments)
            return LoadRequest(HapticFormat.named(map["format"]), stringOf(map, "path"), levelOf(map))
        }
    }
}

/**
 * The arguments of `play`: a [LoadRequest] with the id the Dart side gave the playback for
 * `abortPlayback`, the options as the engine's players take them: the seek in milliseconds, which
 * the Dart side sends in seconds, and whether the video views play along.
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
    val playsVideo: Boolean
) {
    companion object {
        /** @throws IllegalArgumentException if [arguments] isn't a map of the arguments */
        fun of(arguments: Any?): PlaybackRequest {
            val map = mapOf(arguments)
            return PlaybackRequest(
                playbackId = numberOf(map, "playbackId").toInt(),
                load = LoadRequest.of(arguments),
                seekMillis = (numberOf(map, "seek").toDouble() * 1000).roundToLong(),
                amplitudeScale = numberOf(map, "amplitudeScale").toDouble(),
                frequencyOffset = numberOf(map, "frequencyOffset").toDouble(),
                durationScale = numberOf(map, "durationScale").toDouble(),
                accuratePulses = map["accuratePulses"] == true,
                audioVolume = numberOf(map, "audioVolume").toDouble(),
                playsVideo = map["playsVideo"] == true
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
 * @param source A video as the Dart side names it: an http(s) URL, a file URI, an absolute path in
 * the filesystem or a path in the app's assets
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

/** @return The haptic support level of [map], or null for the device's: -1, or none */
private fun levelOf(map: Map<*, *>): Int? {
    val level = (map["hapticSupportLevel"] as? Number)?.toInt() ?: return null
    return if (level < 0) null else level
}
