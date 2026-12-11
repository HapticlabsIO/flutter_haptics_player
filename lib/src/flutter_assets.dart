/// The key Flutter stores the asset called [name] under, which its asset
/// bundles also look assets up by: [name] with the characters URL-encoded that
/// the path of a URL doesn't take, such as spaces.
String flutterAssetKey(String name) => Uri(path: Uri.encodeFull(name)).path;

/// The arguments the native side finds the file at [path] by: the path as it
/// is, for a file in the filesystem, in the app's assets on Android or in its
/// main bundle on iOS, and the key of the Flutter asset of that name, which it
/// reads where there is no such file.
Map<String, Object> fileArguments(String path) => {
  'path': path,
  'assetKey': flutterAssetKey(path),
};
