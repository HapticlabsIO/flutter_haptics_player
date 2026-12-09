package io.hapticlabs.flutter_player

import io.hapticlabs.engine.HapticMetadata
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNull
import kotlin.time.Duration
import kotlin.time.Duration.Companion.milliseconds

/*
 * Tests what the Dart side sends and reads, as the method channel delivers it: Dart ints as
 * Int or Long, Dart doubles as Double. Run with `./gradlew testDebugUnitTest` in `example/android/`.
 */
internal class EngineRequestsTest {
    private val playArguments = mapOf(
        "playbackId" to 7,
        "format" to "xml",
        "path" to "Android samples/heartbeat.xml",
        "hapticSupportLevel" to 3,
        "seek" to 1.5,
        "amplitudeScale" to 0.5,
        "frequencyOffset" to -0.25,
        "durationScale" to 2.0,
        "accuratePulses" to true,
        "audioVolume" to 0.75,
        "videoViewId" to 4,
        "loop" to true
    )

    @Test
    fun playbackRequest_readsTheOptionsAsThePlayersTakeThem() {
        val request = PlaybackRequest.of(playArguments)

        assertEquals(
            PlaybackRequest(
                playbackId = 7,
                load = LoadRequest(HapticFormat.XML, "Android samples/heartbeat.xml", 3),
                seekMillis = 1500,
                amplitudeScale = 0.5,
                frequencyOffset = -0.25,
                durationScale = 2.0,
                accuratePulses = true,
                audioVolume = 0.75,
                videoViewId = 4,
                loop = true
            ),
            request
        )
    }

    @Test
    fun playbackRequest_takesLongIdsAndIntegralDoubles() {
        val request = PlaybackRequest.of(playArguments + mapOf("playbackId" to 8L, "seek" to 2))

        assertEquals(8, request.playbackId)
        assertEquals(2000, request.seekMillis)
    }

    @Test
    fun playbackRequest_playsOnceWithoutVideoUnlessAsked() {
        val request = PlaybackRequest.of(playArguments - "videoViewId" - "loop")

        assertEquals(-1, request.videoViewId)
        assertEquals(false, request.loop)
    }

    @Test
    fun videoRequest_readsTheSeekInMilliseconds() {
        val request = VideoRequest.of(mapOf("playbackId" to 3, "videoViewId" to 4L, "seek" to 1.25, "loop" to true))

        assertEquals(VideoRequest(playbackId = 3, videoViewId = 4, seekMillis = 1250, loop = true), request)
    }

    @Test
    fun loadRequest_takesTheDevicesLevelAsMinusOneOrNone() {
        val arguments = mapOf("format" to "ahap", "path" to "AHAP/Button.ahap")

        assertNull(LoadRequest.of(arguments + ("hapticSupportLevel" to -1)).hapticSupportLevel)
        assertNull(LoadRequest.of(arguments).hapticSupportLevel)
        assertEquals(0, LoadRequest.of(arguments + ("hapticSupportLevel" to 0)).hapticSupportLevel)
    }

    @Test
    fun requests_rejectWhatIsntTheirs() {
        assertFailsWith<IllegalArgumentException> { LoadRequest.of("AHAP/Button.ahap") }
        assertFailsWith<IllegalArgumentException> { LoadRequest.of(mapOf("format" to "hac", "path" to "a.hac")) }
        assertFailsWith<IllegalArgumentException> { LoadRequest.of(mapOf("format" to "ahap")) }
        assertFailsWith<IllegalArgumentException> { PlaybackRequest.of(playArguments - "seek") }
        assertFailsWith<IllegalArgumentException> { HapticFormat.named(null) }
    }

    @Test
    fun channelMap_sendsTheDurationInSecondsOrMinusOne() {
        val finite = HapticMetadata(listOf("chime.wav"), 1250.milliseconds, true, false)
        val infinite = HapticMetadata(emptyList(), Duration.INFINITE, false, false)

        assertEquals(
            mapOf("mediaPaths" to listOf("chime.wav"), "duration" to 1.25, "referencesAudio" to true, "referencesVideo" to false),
            channelMapOf(finite)
        )
        assertEquals(-1.0, channelMapOf(infinite)["duration"])
    }

    @Test
    fun videoSource_readsAssetsAsAssetUris() {
        assertEquals("asset:///AHAP/sintel.mp4", videoSourceOf("AHAP/sintel.mp4"))
        assertEquals("asset:///Android%20samples/a%23b.mp4", videoSourceOf("Android samples/a#b.mp4"))
        assertEquals("/sdcard/video.mp4", videoSourceOf("/sdcard/video.mp4"))
        assertEquals("https://example.com/video.mp4", videoSourceOf("https://example.com/video.mp4"))
        assertEquals("file:///sdcard/video.mp4", videoSourceOf("file:///sdcard/video.mp4"))
    }
}
