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
    /** Finds files in an app whose assets are [assets], with its Flutter assets under `flutter_assets/` */
    private fun filesOfAppWith(vararg assets: String) =
        FileFinder(isAsset = { it in assets }, flutterAssetPath = { assetKey -> "flutter_assets/$assetKey" })

    private val noAssets = filesOfAppWith()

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
        val request = PlaybackRequest.of(playArguments, noAssets)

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
        val request = PlaybackRequest.of(playArguments + mapOf("playbackId" to 8L, "seek" to 2), noAssets)

        assertEquals(8, request.playbackId)
        assertEquals(2000, request.seekMillis)
    }

    @Test
    fun playbackRequest_playsOnceWithoutVideoUnlessAsked() {
        val request = PlaybackRequest.of(playArguments - "videoViewId" - "loop", noAssets)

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

        assertNull(LoadRequest.of(arguments + ("hapticSupportLevel" to -1), noAssets).hapticSupportLevel)
        assertNull(LoadRequest.of(arguments, noAssets).hapticSupportLevel)
        assertEquals(0, LoadRequest.of(arguments + ("hapticSupportLevel" to 0), noAssets).hapticSupportLevel)
    }

    @Test
    fun requests_rejectWhatIsntTheirs() {
        assertFailsWith<IllegalArgumentException> { LoadRequest.of("AHAP/Button.ahap", noAssets) }
        assertFailsWith<IllegalArgumentException> { LoadRequest.of(mapOf("format" to "hac", "path" to "a.hac"), noAssets) }
        assertFailsWith<IllegalArgumentException> { LoadRequest.of(mapOf("format" to "ahap"), noAssets) }
        assertFailsWith<IllegalArgumentException> { PlaybackRequest.of(playArguments - "seek", noAssets) }
        assertFailsWith<IllegalArgumentException> { HapticFormat.named(null) }
        assertFailsWith<IllegalArgumentException> { noAssets.pathOf("AHAP/sintel.mp4") }
        assertFailsWith<IllegalArgumentException> { noAssets.pathOf(mapOf("assetKey" to "AHAP/sintel.mp4")) }
    }

    @Test
    fun fileFinder_findsFlutterAssetsByTheirKey() {
        val files = filesOfAppWith("flutter_assets/haptics/My%20clip.ahap")
        val arguments = mapOf("path" to "haptics/My clip.ahap", "assetKey" to "haptics/My%20clip.ahap")

        assertEquals("flutter_assets/haptics/My%20clip.ahap", files.pathOf(arguments))
        assertEquals(
            LoadRequest(HapticFormat.AHAP, "flutter_assets/haptics/My%20clip.ahap", null),
            LoadRequest.of(arguments + ("format" to "ahap"), files)
        )
        assertEquals(
            "flutter_assets/haptics/My%20clip.ahap",
            PlaybackRequest.of(playArguments + arguments, files).load.path
        )
    }

    @Test
    fun fileFinder_prefersTheAppsOwnAssets() {
        // What apps played before the plugin read Flutter assets
        val files = filesOfAppWith("AHAP/Button.ahap", "flutter_assets/AHAP/Button.ahap")

        assertEquals("AHAP/Button.ahap", files.pathOf(mapOf("path" to "AHAP/Button.ahap", "assetKey" to "AHAP/Button.ahap")))
    }

    @Test
    fun fileFinder_keepsThePathOfWhatItDoesNotFind() {
        val arguments = mapOf("path" to "haptics/missing.ahap", "assetKey" to "haptics/missing.ahap")

        assertEquals("haptics/missing.ahap", noAssets.pathOf(arguments))
    }

    @Test
    fun fileFinder_leavesAbsolutePathsAndUrlsAlone() {
        // Even if a Flutter asset happens to have their name
        val files = FileFinder(isAsset = { true }, flutterAssetPath = { assetKey -> "flutter_assets/$assetKey" })

        for (path in listOf("/sdcard/video.mp4", "https://example.com/video.mp4", "file:///sdcard/video.mp4")) {
            assertEquals(path, files.pathOf(mapOf("path" to path, "assetKey" to path)))
        }
    }

    @Test
    fun fileFinder_readsPathsWithoutAKeyAsTheyAre() {
        val files = filesOfAppWith("flutter_assets/haptics/heartbeat.ahap")

        assertEquals("haptics/heartbeat.ahap", files.pathOf(mapOf("path" to "haptics/heartbeat.ahap")))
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
        // The key of a Flutter asset is the name of its file, so its "%" is part of the path
        assertEquals("asset:///flutter_assets/videos/My%2520clip.mp4", videoSourceOf("flutter_assets/videos/My%20clip.mp4"))
        assertEquals("/sdcard/video.mp4", videoSourceOf("/sdcard/video.mp4"))
        assertEquals("https://example.com/video.mp4", videoSourceOf("https://example.com/video.mp4"))
        assertEquals("file:///sdcard/video.mp4", videoSourceOf("file:///sdcard/video.mp4"))
    }
}
