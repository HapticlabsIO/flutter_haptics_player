import CoreMedia
import Flutter
import UIKit

/// Forwards the method channel `hapticlabs_player` to `HapticlabsPlayer`, whose sources and the
/// haptics engine's compile into this module, turning its callbacks into results.
///
/// Flutter calls `handle` on the main thread, which the player is called from.
public class HapticlabsFlutterPlayer: NSObject, FlutterPlugin {
  /// What aborts the playbacks in progress, by the ids the Dart side gave them
  private var playbacks: [Int: @MainActor () -> Void] = [:]

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "hapticlabs_player", binaryMessenger: registrar.messenger())
    let instance = HapticlabsFlutterPlayer()
    registrar.addMethodCallDelegate(instance, channel: channel)
    registrar.register(
      HapticlabsVideoViewFactory(messenger: registrar.messenger()),
      withId: HapticlabsVideoViewFactory.viewType)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    MainActor.assumeIsolated {
      do {
        try handleOnMainActor(call, result: result)
      } catch let error as ArgumentError {
        result(FlutterError(code: "invalid_argument", message: error.message, details: nil))
      } catch {
        result(FlutterError(code: "invalid_argument", message: "\(error)", details: nil))
      }
    }
  }

  /// - Throws: `ArgumentError` if the arguments aren't what the method takes
  @MainActor
  private func handleOnMainActor(_ call: FlutterMethodCall, result: @escaping FlutterResult) throws {
    let player = HapticlabsPlayer.shared
    switch call.method {
    case "play":
      let request = try PlaybackRequest(call.arguments)
      startPlayback(
        id: request.playbackId, videoViewId: request.videoViewId, seek: request.seek, result: result
      ) { onStart, completion in
        if request.loop, let videoView = HapticlabsVideoViewFactory.videoView(withId: request.videoViewId) {
          return player.playLooping(
            path: request.path, seek: request.seek, amplitudeScale: request.amplitudeScale,
            frequencyOffset: request.frequencyOffset, durationScale: request.durationScale,
            audioVolume: request.audioVolume, along: videoView, onStart: onStart,
            completion: completion)
        }
        return player.play(
          path: request.path, seek: request.seek, amplitudeScale: request.amplitudeScale,
          frequencyOffset: request.frequencyOffset, durationScale: request.durationScale,
          audioVolume: request.audioVolume,
          onStart: Self.playingAlong(request.videoViewId, onStart), completion: completion)
      }
    case "playVideo":
      let request = try VideoRequest(call.arguments)
      let duration = HapticlabsVideoViewFactory.videoView(withId: request.videoViewId)?.duration
      startPlayback(
        id: request.playbackId, videoViewId: request.videoViewId, seek: request.seek, result: result
      ) { onStart, completion in
        Self.playClock(
          seek: request.seek, duration: duration, loop: request.loop,
          onStart: Self.playingAlong(request.videoViewId, onStart), completion: completion)
      }
    case "abortPlayback":
      playbacks[try Arguments.int(call.arguments, "playbackId")]?()
      result(nil)
    case "preload":
      let request = try LoadRequest(call.arguments)
      player.preload(path: request.path) { result(nil) }
    case "unload":
      let request = try LoadRequest(call.arguments)
      player.unload(path: request.path)
      result(nil)
    case "unloadAll":
      try Arguments.requireAhap(call.arguments)
      player.unloadAll()
      result(nil)
    case "clearCache":
      player.clearCache()
      result(nil)
    case "getMetadata":
      let request = try LoadRequest(call.arguments)
      player.getMetadata(path: request.path) { metadata in
        result(metadata.map(Self.channelMap))
      }
    case "playPredefinedHaptics":
      player.playPredefinedIOSVibration(try Arguments.string(call.arguments, "effectName"))
      result(nil)
    case "setHapticsMute":
      player.isHapticsMuted = try Arguments.bool(call.arguments, "mute")
      result(nil)
    case "setAudioMute":
      player.isAudioMuted = try Arguments.bool(call.arguments, "mute")
      result(nil)
    case "isHapticsMuted":
      let muted: Bool = player.isHapticsMuted
      result(muted)
    case "isAudioMuted":
      let muted: Bool = player.isAudioMuted
      result(muted)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// - Returns: `onStart`, which also plays the video view whose platform view has the id
  ///   `videoViewId` along with the playback
  @MainActor
  private static func playingAlong(
    _ videoViewId: Int, _ onStart: @escaping @MainActor (PlaybackStart) -> Void
  ) -> @MainActor (PlaybackStart) -> Void {
    return { start in
      HapticlabsVideoViewFactory.videoView(withId: videoViewId)?.playAlong(start)
      onStart(start)
    }
  }

  /// Starts a playback with `play`, which takes the start and completion callbacks and returns
  /// what aborts it, and sends `result` once it completes or is aborted with `abortPlayback` where
  /// it was then, in seconds of its time. `play` plays the video view whose platform view has the
  /// id `videoViewId` along, if any, such as through `playingAlong`: once the playback ends, it
  /// goes back to its start, and once it's aborted, it stays where it is.
  @MainActor
  private func startPlayback(
    id: Int, videoViewId: Int, seek: TimeInterval, result: @escaping FlutterResult,
    play: (
      _ onStart: @escaping @MainActor (PlaybackStart) -> Void,
      _ completion: @escaping @MainActor () -> Void
    ) -> @MainActor () -> Void
  ) {
    // Registered before playing, so that a playback that completes at once unregisters itself
    playbacks[id] = {}
    var start: PlaybackStart?
    var isAborted = false
    let abort = play({ playbackStart in
      start = playbackStart
    }) { [self] in
      let videoView = HapticlabsVideoViewFactory.videoView(withId: videoViewId)
      if isAborted {
        videoView?.pause()
      } else {
        videoView?.rewind()
      }
      playbacks[id] = nil
      result(start.map { Self.hostTimeNow() - $0.hostTime } ?? seek)
    }
    if playbacks[id] != nil {
      playbacks[id] = {
        isAborted = true
        abort()
      }
    }
  }

  /// Plays nothing but time, for a video without haptics: starts right away from `seek`, and
  /// completes once `duration` passed, if it's known, or when aborted. With `loop`, it starts again
  /// from the start each time `duration` passed instead, until aborted.
  ///
  /// - Returns: What aborts it
  @MainActor
  private static func playClock(
    seek: TimeInterval, duration: TimeInterval?, loop: Bool,
    onStart: @escaping @MainActor (PlaybackStart) -> Void,
    completion: @escaping @MainActor () -> Void
  ) -> @MainActor () -> Void {
    var completion: (@MainActor () -> Void)? = completion
    let complete: @MainActor () -> Void = {
      let pending = completion
      completion = nil
      pending?()
    }
    var startHostTime = hostTimeNow() - seek
    onStart(PlaybackStart(hostTime: startHostTime, mediaRate: 1))
    // OnTimeTimer rather than Task.sleep, which woke 5% late on an iPhone
    var roundEnd: OnTimeTimer?
    /// Waits until the round that started at `startHostTime` ended
    func waitForRoundEnd(of duration: TimeInterval) {
      roundEnd = OnTimeTimer(after: startHostTime + duration - hostTimeNow()) {
        guard loop, duration > 0 else {
          roundEnd = nil
          complete()
          return
        }
        // From where the last round ended, so that the rounds don't drift
        startHostTime += duration
        onStart(PlaybackStart(hostTime: startHostTime, mediaRate: 1))
        waitForRoundEnd(of: duration)
      }
    }
    if let duration {
      waitForRoundEnd(of: duration)
    }
    return {
      roundEnd?.cancel()
      roundEnd = nil
      complete()
    }
  }

  /// - Returns: The time of the host time clock, which `PlaybackStart` counts in, in seconds
  private static func hostTimeNow() -> TimeInterval {
    CMClockGetTime(CMClockGetHostTimeClock()).seconds
  }

  /// - Returns: The metadata as the Dart side reads it: the duration in seconds, or -1 if it's
  ///   infinite
  private static func channelMap(_ metadata: HapticMetadata) -> [String: Any] {
    [
      "mediaPaths": metadata.mediaPaths,
      "duration": metadata.duration.isFinite ? metadata.duration : -1,
      "referencesAudio": metadata.referencesAudio,
      "referencesVideo": metadata.referencesVideo,
    ]
  }

  /// An argument the Dart side sent that the method doesn't take
  private struct ArgumentError: Error {
    let message: String
  }

  /// The arguments of `preload`, `unload` and `getMetadata`: an AHAP file, where `FileFinder`
  /// found it. `hapticSupportLevel` is Android's and ignored.
  private struct LoadRequest {
    let path: String

    init(_ arguments: Any?) throws {
      let map = try Arguments.dictionary(arguments)
      try Arguments.requireAhap(map["format"])
      let namedPath = try Arguments.string(map["path"], "path")
      path = FileFinder.path(of: namedPath, assetKey: map["assetKey"] as? String)
    }
  }

  /// The arguments of `play`: a `LoadRequest` with the id the Dart side gave the playback for
  /// `abortPlayback`, the options as the player takes them, the video view that plays along, by
  /// the id of its platform view, -1 for none, and whether the file and its video loop.
  /// `accuratePulses` is Android's and ignored.
  private struct PlaybackRequest {
    let playbackId: Int
    let path: String
    let seek: TimeInterval
    let amplitudeScale: Double
    let frequencyOffset: Double
    let durationScale: Double
    let audioVolume: Double
    let videoViewId: Int
    let loop: Bool

    init(_ arguments: Any?) throws {
      let map = try Arguments.dictionary(arguments)
      playbackId = try Arguments.int(map["playbackId"], "playbackId")
      path = try LoadRequest(arguments).path
      seek = try Arguments.double(map["seek"], "seek")
      amplitudeScale = try Arguments.double(map["amplitudeScale"], "amplitudeScale")
      frequencyOffset = try Arguments.double(map["frequencyOffset"], "frequencyOffset")
      durationScale = try Arguments.double(map["durationScale"], "durationScale")
      audioVolume = try Arguments.double(map["audioVolume"], "audioVolume")
      videoViewId = (map["videoViewId"] as? NSNumber)?.intValue ?? -1
      loop = map["loop"] as? Bool ?? false
    }
  }

  /// The arguments of `playVideo`: the id the Dart side gave the playback for `abortPlayback`,
  /// the video view that plays by itself, by the id of its platform view, where it starts, and
  /// whether it loops.
  private struct VideoRequest {
    let playbackId: Int
    let videoViewId: Int
    let seek: TimeInterval
    let loop: Bool

    init(_ arguments: Any?) throws {
      let map = try Arguments.dictionary(arguments)
      playbackId = try Arguments.int(map["playbackId"], "playbackId")
      videoViewId = try Arguments.int(map["videoViewId"], "videoViewId")
      seek = try Arguments.double(map["seek"], "seek")
      loop = map["loop"] as? Bool ?? false
    }
  }

  /// Reads the arguments as the method channel delivers them: Dart maps as dictionaries, Dart
  /// numbers and booleans as `NSNumber`s
  private enum Arguments {
    static func dictionary(_ arguments: Any?) throws -> [String: Any] {
      guard let map = arguments as? [String: Any] else {
        throw ArgumentError(message: "Expected a map of arguments, got \(String(describing: arguments))")
      }
      return map
    }

    static func string(_ value: Any?, _ name: String) throws -> String {
      guard let string = value as? String else {
        throw ArgumentError(message: "Expected a string for \(name), got \(String(describing: value))")
      }
      return string
    }

    static func number(_ value: Any?, _ name: String) throws -> NSNumber {
      guard let number = value as? NSNumber else {
        throw ArgumentError(message: "Expected a number for \(name), got \(String(describing: value))")
      }
      return number
    }

    static func double(_ value: Any?, _ name: String) throws -> Double {
      try number(value, name).doubleValue
    }

    static func int(_ value: Any?, _ name: String) throws -> Int {
      try number(value, name).intValue
    }

    static func bool(_ value: Any?, _ name: String) throws -> Bool {
      guard let bool = value as? Bool else {
        throw ArgumentError(message: "Expected a boolean for \(name), got \(String(describing: value))")
      }
      return bool
    }

    /// - Throws: `ArgumentError` unless `format` is `ahap`, the one format that plays on iOS
    static func requireAhap(_ format: Any?) throws {
      guard try string(format, "format") == "ahap" else {
        throw ArgumentError(message: "\(format ?? "nil") files don't play on iOS")
      }
    }
  }
}
