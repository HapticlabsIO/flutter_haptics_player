import Flutter
import Foundation

/// Finds the files the Dart side names, which may be Flutter assets: it sends each `path` with
/// the `assetKey` that Flutter stores an asset of that name under.
enum FileFinder {
  /// - Parameters:
  ///   - path: A file as the Dart side names it: an absolute path in the filesystem, a URL, a
  ///     path in the main bundle or the name of a Flutter asset
  ///   - assetKey: The key Flutter stores an asset of that name under, if the Dart side sent one
  /// - Returns: The path the player reads the file from: `path`, or that of the Flutter asset
  ///   where the main bundle has no file at `path`, so that apps keep playing the files they
  ///   played before the plugin read Flutter assets
  static func path(of path: String, assetKey: String?) -> String {
    guard let assetKey, !path.hasPrefix("/"), !path.contains("://"), !isInMainBundle(path) else {
      return path
    }
    let assetPath = FlutterDartProject.lookupKey(forAsset: assetKey)
    return isInMainBundle(assetPath) ? assetPath : path
  }

  /// - Returns: Whether the main bundle has a file at `path`
  private static func isInMainBundle(_ path: String) -> Bool {
    guard let resources = Bundle.main.resourceURL else {
      return false
    }
    return FileManager.default.fileExists(atPath: resources.appendingPathComponent(path).path)
  }
}
