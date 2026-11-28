import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Snoop Gallery: generates the launcher icon/name variants.
///
/// - colourways for `mipmap-*` / `drawable-nodpi` and the adaptive icon XML
/// - preview PNGs for the in-app picker (`assets/snoop_icons`)
/// - the `activity-alias` block of `AndroidManifest.xml`
/// - the label table used by the app (`lib/services/snoop_launcher_icons.g.dart`)
///
/// Run from the app directory: `dart run tool/gen_snoop_launcher.dart`.

const _languages = ['en', 'pt', 'es', 'fr', 'de', 'it', 'ru', 'zh', 'ja', 'ko'];

const _words = {
  'en': 'Gallery',
  'pt': 'Galeria',
  'es': 'Galería',
  'fr': 'Galerie',
  'de': 'Galerie',
  'it': 'Galleria',
  'ru': 'Галерея',
  'zh': '图库',
  'ja': 'ギャラリー',
  'ko': '갤러리',
};

class _Preset {
  final int id;
  final String suffix;
  final String? brand;
  final int? accent;

  const _Preset(this.id, {this.suffix = '', this.brand, this.accent});
}

const _presets = <_Preset>[
  _Preset(1, suffix: ' Snoop'),
  _Preset(2, accent: 0x22D3EE),
  _Preset(3, suffix: ' SNP', accent: 0x10B981),
  _Preset(4, suffix: ' Glass', accent: 0x3B82F6),
  _Preset(5, suffix: ' Rose', accent: 0xFB7185),
  _Preset(6, suffix: ' Neon', accent: 0xE879F9),
  _Preset(7, suffix: ' Lime', accent: 0xA3E635),
  _Preset(8, suffix: ' Gold', accent: 0xFFC42E),
  _Preset(9, brand: 'Snoop Gallery'),
];

const _densities = {
  'mdpi': 48,
  'hdpi': 72,
  'xhdpi': 96,
  'xxhdpi': 144,
  'xxxhdpi': 192,
};

const _artSize = 432;

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

String _label(_Preset p, String lang) => p.brand ?? '${_words[lang]}${p.suffix}';

String _aliasName(_Preset p, String? lang) => lang == null ? 'SnoopIcon${p.id}' : 'SnoopIcon${p.id}_${_cap(lang)}';

double _mix(double a, double b, double t) => a + (b - a) * t.clamp(0.0, 1.0);

img.Image _colorway(img.Image art, int accent) {
  final c = img.ColorRgb8((accent >> 16) & 0xFF, (accent >> 8) & 0xFF, accent & 0xFF);
  final size = art.width;
  final out = img.Image(width: size, height: size, numChannels: 3);
  const band = 0.22;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final p = art.getPixel(x, y);
      final d = [x, y, size - 1 - x, size - 1 - y].reduce(math.min) / size;
      final w = math.pow(math.max(0.0, 1 - (d / band)), 1.8).toDouble() * 0.92;
      const tint = 0.14;
      out.setPixelRgb(
        x,
        y,
        _mix(_mix(p.r.toDouble(), c.r.toDouble(), tint), c.r.toDouble(), w).round(),
        _mix(_mix(p.g.toDouble(), c.g.toDouble(), tint), c.g.toDouble(), w).round(),
        _mix(_mix(p.b.toDouble(), c.b.toDouble(), tint), c.b.toDouble(), w).round(),
      );
    }
  }
  return out;
}

void main() {
  final res = Directory('android/app/src/main/res');
  final source = img.decodeImage(File('${res.path}/drawable-nodpi/ic_launcher_foreground.png').readAsBytesSync())!;
  final art = img.copyResize(source, width: _artSize, height: _artSize, interpolation: img.Interpolation.cubic);
  final previewsDir = Directory('assets/snoop_icons')..createSync(recursive: true);

  for (final p in _presets) {
    final artwork = p.accent == null ? art : _colorway(art, p.accent!);

    if (p.accent != null) {
      File('${res.path}/drawable-nodpi/ic_launcher_snoop_${p.id}.png').writeAsBytesSync(img.encodePng(artwork));
      File('${res.path}/mipmap-anydpi-v26/ic_launcher_snoop_${p.id}.xml').writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_snoop_${p.id}" />
</adaptive-icon>
''');
    }

    for (final entry in _densities.entries) {
      final icon = img.copyResize(artwork, width: entry.value, height: entry.value, interpolation: img.Interpolation.cubic);
      if (p.accent != null) {
        File('${res.path}/mipmap-${entry.key}/ic_launcher_snoop_${p.id}.png').writeAsBytesSync(img.encodePng(icon));
      } else if (entry.key == 'xxxhdpi') {
        File('${previewsDir.path}/snoop_${p.id}.png').writeAsBytesSync(img.encodePng(icon));
      }
    }
    if (p.accent != null) {
      final preview = img.copyResize(artwork, width: 192, height: 192, interpolation: img.Interpolation.cubic);
      File('${previewsDir.path}/snoop_${p.id}.png').writeAsBytesSync(img.encodePng(preview));
    }
  }

  // activity-alias block
  final buffer = StringBuffer();
  for (final p in _presets) {
    final langs = p.brand != null ? <String?>[null] : _languages.cast<String?>();
    for (final lang in langs) {
      final icon = p.accent == null ? '@mipmap/ic_launcher' : '@mipmap/ic_launcher_snoop_${p.id}';
      final enabled = p.id == 1 && (lang == 'en' || lang == null);
      buffer.writeln('        <activity-alias');
      buffer.writeln('            android:name=".${_aliasName(p, lang)}"');
      buffer.writeln('            android:enabled="$enabled"');
      buffer.writeln('            android:exported="true"');
      buffer.writeln('            android:icon="$icon"');
      buffer.writeln('            android:label="${_label(p, lang ?? 'en')}"');
      buffer.writeln('            android:roundIcon="$icon"');
      buffer.writeln('            android:targetActivity=".MainActivity">');
      buffer.writeln('            <intent-filter>');
      buffer.writeln('                <action android:name="android.intent.action.MAIN" />');
      buffer.writeln('                <category android:name="android.intent.category.DEFAULT" />');
      buffer.writeln('                <category android:name="android.intent.category.LAUNCHER" />');
      buffer.writeln('                <category android:name="android.intent.category.LEANBACK_LAUNCHER" />');
      buffer.writeln('            </intent-filter>');
      buffer.writeln('        </activity-alias>');
    }
  }

  final manifest = File('android/app/src/main/AndroidManifest.xml');
  final text = manifest.readAsStringSync();
  const begin = '<!-- BEGIN SNOOP LAUNCHER ALIASES -->';
  const end = '<!-- END SNOOP LAUNCHER ALIASES -->';
  final start = text.indexOf(begin);
  final stop = text.indexOf(end);
  if (start < 0 || stop < 0 || stop < start) {
    stderr.writeln('manifest markers not found');
    exitCode = 1;
    return;
  }
  manifest.writeAsStringSync(text.replaceRange(start, stop + end.length, '$begin\n$buffer$end'));

  // dart data
  final labels = <String, List<String>>{
    for (final lang in _languages) lang: [for (final p in _presets) _label(p, lang)],
  };
  final dart = StringBuffer();
  dart.writeln('// GENERATED FILE - run dart run tool/gen_snoop_launcher.dart to refresh.');
  dart.writeln('');
  dart.writeln('/// Languages with their own launcher label for each icon option.');
  dart.writeln('const List<String> snoopLauncherLanguages = ${jsonEncode(_languages)};');
  dart.writeln('');
  dart.writeln('/// Launcher labels per language, in the same order as the icon options.');
  dart.writeln('const Map<String, List<String>> snoopLauncherLabels = ${jsonEncode(labels)};');
  dart.writeln('');
  dart.writeln('/// Preview assets for the in-app picker, in the same order.');
  dart.writeln('const List<String> snoopLauncherPreviews = ${jsonEncode([for (final p in _presets) 'assets/snoop_icons/snoop_${p.id}.png'])};');
  File('lib/services/snoop_launcher_icons.g.dart').writeAsStringSync(dart.toString());

  print('generated ${_presets.length} icon options');
}
