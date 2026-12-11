import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The folder of Flutter assets, declared in pubspec.yaml, that the presets of
/// Hapticlabs Studio are in: AHAP files, with the audio one of them links.
const presetsFolder = 'haptics/';

/// The AHAP files among [assets] in [presetsFolder], by the folder they're in.
Map<String, List<String>> presetsByFolder(Iterable<String> assets) {
  final presets = <String, List<String>>{};
  for (final asset in assets) {
    if (asset.startsWith(presetsFolder) && asset.endsWith('.ahap')) {
      final folder = asset.substring(0, asset.lastIndexOf('/'));
      presets.putIfAbsent(folder, () => []).add(asset);
    }
  }
  return presets;
}

/// The name of the file at [path], without its folder and extension
String nameOf(String path) {
  final file = path.substring(path.lastIndexOf('/') + 1);
  return file.substring(0, file.lastIndexOf('.'));
}

/// A button for each preset among the app's Flutter assets.
///
/// The files play by the names they have as assets, without being added to
/// the Android or the Xcode project.
class PresetButtons extends StatefulWidget {
  const PresetButtons({super.key, required this.onPressed});

  /// Called with the path of the preset whose button was pressed
  final void Function(String path) onPressed;

  @override
  State<PresetButtons> createState() => _PresetButtonsState();
}

class _PresetButtonsState extends State<PresetButtons> {
  late final Future<Map<String, List<String>>> _presets =
      AssetManifest.loadFromAssetBundle(
        rootBundle,
      ).then((manifest) => presetsByFolder(manifest.listAssets()));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _presets,
      builder: (context, snapshot) {
        final presets = snapshot.data;
        if (presets == null) {
          return const SizedBox.shrink();
        }
        return Column(
          children: [
            for (final MapEntry(key: folder, value: paths) in presets.entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    Text(folder),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        for (final path in paths)
                          OutlinedButton(
                            onPressed: () => widget.onPressed(path),
                            child: Text(nameOf(path)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
