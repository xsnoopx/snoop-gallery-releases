import 'dart:io';
import 'dart:typed_data';

import 'package:aves/widgets/snoop/snoop_collage_engine.dart';
import 'package:aves/widgets/snoop/snoop_collage_overlay.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Uint8List _photo(int seed, int width, int height) {
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final r = (60 + seed * 40 + x % 160).clamp(0, 255);
      final g = (80 + seed * 20 + y % 140).clamp(0, 255);
      final b = (140 + (x + y) % 90).clamp(0, 255);
      image.setPixelRgb(x, y, r, g, b);
    }
  }
  // a bright block so the crop/filters are visible
  img.fillRect(image, x1: 40, y1: 40, x2: width - 40, y2: height ~/ 3, color: img.ColorRgb8(240, 240, 235));
  return Uint8List.fromList(img.encodeJpg(image, quality: 90));
}

void main() {
  testWidgets('collage export', (tester) async {
    final sources = [_photo(0, 900, 1200), _photo(1, 900, 900), _photo(2, 1200, 900)];
    final job = SnoopCollageJob(
      sources: sources,
      cells: [
        0, 0, .5, 1,
        .5, 0, .5, .5,
        .5, .5, .5, .5,
      ],
      aspect: 1,
      border: 36,
      background: 0xEFE6DA,
      longSide: 900,
      radius: 0,
      shape: 0,
      transforms: [100, 0, 0, 100, 0, 0, 100, 0, 0],
      filter: 0,
      transparent: true,
      mixOpacity: 100,
    );
    final pixels = renderCollage(job)!;
    expect(pixels.width, 900);

    final overlay = SnoopCollageOverlay(
      frame: SnoopFrame.polaroid,
      stickers: const [
        SnoopSticker(glyph: 6, x: .16, y: .12, size: .14, rotation: -.3),
        SnoopSticker(glyph: 0, x: .84, y: .2, size: .12, rotation: .4),
      ],
      texts: const [
        SnoopTextBlock(text: 'Snoop', x: .5, y: .5, size: .12, color: 0xFFFFFFFF, rotation: -.05),
      ],
      caption: 'Viagem 2026',
      captionSize: 1,
      captionAlign: 2,
      margin: 18,
    );

    await tester.runAsync(() async {
      final png = await renderSnoopCollageExport(pixels, overlay, transparent: true);
      expect(png, isNotNull);
      File('E:/temp/out_polaroid.png').writeAsBytesSync(png!);

      final taped = overlay.copyWith(frame: SnoopFrame.tape);
      final png2 = await renderSnoopCollageExport(pixels, taped, transparent: false);
      File('E:/temp/out_tape.jpg').writeAsBytesSync(png2!);

      final folded = overlay.copyWith(frame: SnoopFrame.folded, texts: const []);
      final png3 = await renderSnoopCollageExport(pixels, folded, transparent: false);
      File('E:/temp/out_folded.jpg').writeAsBytesSync(png3!);
    });
  });
}