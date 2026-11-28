import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

final accents = <String>[
  '#8B5CF6',
  '#22D3EE',
  '#FFC42E',
  '#10B981',
  '#FB7185',
  '#3B82F6',
];

img.Color _parse(String hex) {
  final v = int.parse(hex.substring(1), radix: 16);
  return img.ColorRgb8((v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF);
}

void main() async {
  final src = img.decodeImage(File('android/app/src/main/res/drawable-nodpi/ic_launcher_foreground.png').readAsBytesSync())!;
  final outDir = Directory('E:/temp/icon_preview2')..createSync(recursive: true);
  const size = 432;
  final art = img.copyResize(src, width: size, height: size, interpolation: img.Interpolation.cubic);
  for (var i = 0; i < accents.length; i++) {
    final c = _parse(accents[i]);
    final out = img.Image(width: size, height: size, numChannels: 3);
    const band = 0.22;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final p = art.getPixel(x, y);
        final d = [x, y, size - 1 - x, size - 1 - y].reduce(math.min) / size;
        final w = math.pow(math.max(0.0, 1 - (d / band)), 1.8).toDouble() * 0.92;
        final tint = 0.14;
        final r = _mix(_mix(p.r.toDouble(), c.r.toDouble(), tint), c.r.toDouble(), w);
        final g = _mix(_mix(p.g.toDouble(), c.g.toDouble(), tint), c.g.toDouble(), w);
        final b = _mix(_mix(p.b.toDouble(), c.b.toDouble(), tint), c.b.toDouble(), w);
        out.setPixelRgb(x, y, r.round(), g.round(), b.round());
      }
    }
    final small = img.copyResize(out, width: 192, height: 192, interpolation: img.Interpolation.cubic);
    File('${outDir.path}/a$i.png').writeAsBytesSync(img.encodePng(small));
  }
  print('done');
}

double _mix(double a, double b, double t) => a + (b - a) * t.clamp(0.0, 1.0);