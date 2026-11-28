import 'package:aves/model/settings/settings.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/snoop_launcher_icons.g.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One launcher icon + name option.
class SnoopAppIconOption {
  final int id;
  final String label;
  final String preview;

  const SnoopAppIconOption(this.id, this.label, this.preview);
}

/// Snoop Gallery: swaps the launcher icon/name without reinstalling.
///
/// Each option is an `activity-alias` targeting `MainActivity` (see
/// `tool/gen_snoop_launcher.dart`). Because the label must match the language
/// chosen *inside* the app, there is one alias per option and language, and the
/// app enables the matching pair: the launcher label cannot be changed at runtime
/// any other way.
class SnoopLauncherIconController extends ChangeNotifier {
  static const _presetKey = 'snoop.launcher.icon';
  static const _platform = MethodChannel('snoop/launcher');

  int _preset = 1;
  bool _loaded = false;

  int get preset => _preset;

  /// Options with the label localized for [languageCode].
  List<SnoopAppIconOption> options(String languageCode) {
    final lang = snoopLauncherLanguages.contains(languageCode) ? languageCode : 'en';
    final labels = snoopLauncherLabels[lang] ?? snoopLauncherLabels['en']!;
    return [
      for (var i = 0; i < labels.length && i < snoopLauncherPreviews.length; i++)
        SnoopAppIconOption(i + 1, labels[i], snoopLauncherPreviews[i]),
    ];
  }

  Future<void> load() async {
    if (_loaded) return;
    _preset = (await securityService.readValue<int>(_presetKey)) ?? 1;
    _loaded = true;
    notifyListeners();
  }

  Future<bool> setPreset(int id) async {
    _preset = id;
    await securityService.writeValue<int>(_presetKey, id);
    notifyListeners();
    return apply();
  }

  /// Enables the alias matching the chosen option and the app language.
  Future<bool> apply() async {
    final alias = aliasFor(_preset, settings.resolvedLocale.languageCode);
    try {
      return await _platform.invokeMethod<bool>('apply', {'alias': alias}) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Alias name as declared in the Android manifest.
  static String aliasFor(int preset, String languageCode) {
    // the traditional brand name is the same in every language: a single alias
    if (preset == 9) return 'SnoopIcon9';
    final lang = snoopLauncherLanguages.contains(languageCode) ? languageCode : 'en';
    return 'SnoopIcon${preset}_${lang[0].toUpperCase()}${lang.substring(1)}';
  }
}

final snoopLauncherIcon = SnoopLauncherIconController();
