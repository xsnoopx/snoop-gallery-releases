import 'dart:typed_data';

import 'package:aves/widgets/snoop/snoop_collage_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _photo(int seed) {
  final image = img.Image(width: 400, height: 400);
  img.fill(image, color: img.ColorRgb8(200, 30, 30));
  return Uint8List.fromList(img.encodeJpg(image));
}

void main() {
  test('alpha check', () {
    final job = SnoopCollageJob(
      sources: [_photo(0)],
      cells: [0, 0, .5, .5],
      aspect: 1,
      border: 40,
      background: 0xEFE6DA,
      longSide: 400,
      radius: 0,
      shape: 0,
      transforms: [100, 0, 0],
      filter: 0,
      transparent: true,
      mixOpacity: 100,
    );
    final pixels = renderCollage(job)!;
    String px(int x, int y) {
      final i = (y * pixels.width + x) * 4;
      return '($x,$y) rgba=' + pixels.rgba.sublist(i, i + 4).join(',');
    }
    print(px(10, 10));
    print(px(350, 350));
    print(px(200, 200));
  });
}