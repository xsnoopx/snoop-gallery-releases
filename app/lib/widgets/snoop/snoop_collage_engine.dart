import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A collage layout: rectangles stored as [x, y, w, h] quartets in the 0..1
/// range, so the same layout works for any preview size and export canvas.
class SnoopCollageLayout {
  const SnoopCollageLayout(this.name, this.cells);

  final String name;
  final List<double> cells;

  int get cellCount => cells.length ~/ 4;

  double left(int i) => cells[i * 4];
  double top(int i) => cells[i * 4 + 1];
  double width(int i) => cells[i * 4 + 2];
  double height(int i) => cells[i * 4 + 3];
}

/// How many cells a layout needs for a given number of photos.
int snoopLayoutCells(int count) => math.max(1, count);

const _gridsByCount = <int, List<List<int>>>{
  2: [[1, 2], [2, 1]],
  3: [[1, 3], [3, 1], [1, 1]],
  4: [[2, 2], [1, 4], [4, 1], [1, 3]],
  5: [[1, 5], [5, 1]],
  6: [[2, 3], [3, 2], [1, 6]],
  7: [[1, 7]],
  8: [[2, 4], [4, 2], [2, 3]],
  9: [[3, 3], [2, 4]],
  10: [[2, 5], [5, 2], [2, 4]],
};

List<double> _grid(int rows, int cols, int count) {
  final out = <double>[];
  final cw = 1 / cols, ch = 1 / rows;
  var placed = 0;
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      if (placed >= count) break;
      // the last filled cell absorbs the empty remainder of the grid
      final last = placed == count - 1;
      final w = last ? 1 - c * cw : cw;
      final h = last && r == rows - 1 ? 1 - r * ch : ch;
      out.addAll([c * cw, r * ch, w, h]);
      placed++;
    }
  }
  return out;
}

List<double> _strips(int count) {
  final out = <double>[];
  final w = 1 / count;
  for (var i = 0; i < count; i++) {
    out.addAll([i * w, 0.0, w, 1.0]);
  }
  return out;
}

List<double> _hero(int count, {required bool left}) {
  final out = <double>[];
  final rest = count - 1;
  if (left) {
    out.addAll([0.0, 0.0, 0.62, 1.0]);
    final h = 1 / rest;
    for (var i = 0; i < rest; i++) {
      out.addAll([0.62, i * h, 0.38, h]);
    }
  } else {
    out.addAll([0.0, 0.0, 1.0, 0.62]);
    final w = 1 / rest;
    for (var i = 0; i < rest; i++) {
      out.addAll([i * w, 0.62, w, 0.38]);
    }
  }
  return out;
}

/// Deterministic guillotine split: plenty of asymmetric mosaics from one seed.
List<double> _mosaic(int count, int seed) {
  final rng = math.Random(seed * 7919 + count * 104729);
  final out = <double>[];

  void slice(double x, double y, double w, double h, int n) {
    if (n <= 1) {
      out.addAll([x, y, w, h]);
      return;
    }
    final vertical = rng.nextBool();
    var a = 1 + rng.nextInt(n - 1);
    if (n >= 4) {
      // keep the split balanced-ish so no sliver cells appear
      final half = n ~/ 2;
      a = math.max(1, math.min(n - 1, half + (rng.nextBool() ? 1 : 0) - (n.isOdd ? 0 : 0)));
    }
    final ratio = 0.34 + rng.nextDouble() * 0.32;
    if (vertical) {
      slice(x, y, w, h * ratio, a);
      slice(x, y + h * ratio, w, h * (1 - ratio), n - a);
    } else {
      slice(x, y, w * ratio, h, a);
      slice(x + w * ratio, y, w * (1 - ratio), h, n - a);
    }
  }

  slice(0, 0, 1, 1, count);
  return out;
}

final _layoutCache = <int, List<SnoopCollageLayout>>{};

/// Layouts available for a collage of [count] photos: real grids, strips,
/// hero compositions and a couple of dozen mosaics.
List<SnoopCollageLayout> snoopLayoutsFor(int count) {
  final n = count.clamp(1, 10);
  final cached = _layoutCache[n];
  if (cached != null) return cached;

  final out = <SnoopCollageLayout>[];
  out.add(SnoopCollageLayout('Colunas', _strips(n)));
  out.add(SnoopCollageLayout('Linhas', _grid(n, 1, n)));
  for (final grid in _gridsByCount[n] ?? const <List<int>>[]) {
    final rows = grid[0], cols = grid[1];
    if (rows * cols < n) continue;
    out.add(SnoopCollageLayout('$cols\u00d7$rows', _grid(rows, cols, n)));
  }
  if (n >= 3) {
    out.add(SnoopCollageLayout('Destaque \u00e0 esquerda', _hero(n, left: true)));
    out.add(SnoopCollageLayout('Destaque no topo', _hero(n, left: false)));
  }
  final mosaicCount = n <= 2 ? 4 : 18;
  for (var seed = 1; seed <= mosaicCount; seed++) {
    out.add(SnoopCollageLayout('Mosaico $seed', _mosaic(n, seed)));
  }
  _layoutCache[n] = out;
  return out;
}

/// A single cell covering the whole canvas, used by the mix (two photos in
/// one frame) mode.
const snoopMixLayout = SnoopCollageLayout('Misturar', [0.0, 0.0, 1.0, 1.0]);

/// Photo effects available for the whole collage.
const snoopCollageFilters = <String>[
  'Original',
  'Preto e branco',
  'S\u00e9pia',
  'V\u00edvido',
  'Suave',
  'Alto contraste',
  'Vintage',
  'Quente',
  'Frio',
];

/// Everything the renderer needs. Lives in its own class so it can be sent to
/// an isolate with `compute`.
class SnoopCollageJob {
  const SnoopCollageJob({
    required this.sources,
    required this.cells,
    required this.aspect,
    required this.border,
    required this.background,
    required this.longSide,
    required this.radius,
    required this.shape,
    required this.transforms,
    required this.filter,
    required this.text,
    required this.textSize,
    required this.textAlign,
    required this.mixOpacity,
  });

  final List<Uint8List> sources;
  final List<double> cells;
  final double aspect;
  final int border;
  final int background;
  final int longSide;
  
  /// Corner radius in export pixels.
  final int radius;

  /// 0 square, 1 rounded corners, 2 circle.
  final int shape;

  /// Per cell: [zoom * 100, quarter turns, flip 0/1].
  final List<int> transforms;

  final int filter;
  final String text;
  final int textSize;
  final int textAlign;

  /// Opacity of the second photo when a single cell mixes two photos.
  final int mixOpacity;
}

Uint8List? renderCollage(SnoopCollageJob job) {
  final count = job.cells.length ~/ 4;
  if (count == 0 || job.sources.isEmpty) return null;

  final width = job.longSide;
  final height = math.max(1, (width / job.aspect).round());
  final buffer = Uint8List(width * height * 3);
  final bgR = (job.background >> 16) & 0xFF;
  final bgG = (job.background >> 8) & 0xFF;
  final bgB = job.background & 0xFF;
  final bgRow = Uint8List(width * 3);
  for (var x = 0; x < width; x++) {
    bgRow[x * 3] = bgR;
    bgRow[x * 3 + 1] = bgG;
    bgRow[x * 3 + 2] = bgB;
  }
  for (var y = 0; y < height; y++) {
    buffer.setRange(y * width * 3, (y + 1) * width * 3, bgRow);
  }

  final inset = job.border ~/ 2;
  // a single cell can stack photos on top of each other (mix mode)
  final limit = math.min(count == 1 ? job.sources.length : count, job.sources.length);
  for (var i = 0; i < limit; i++) {
    final slot = i < count ? i : 0;
    final left = (job.cells[slot * 4] * width).round() + inset;
    final top = (job.cells[slot * 4 + 1] * height).round() + inset;
    final cellW = (job.cells[slot * 4 + 2] * width).round() - inset * 2;
    final cellH = (job.cells[slot * 4 + 3] * height).round() - inset * 2;
    if (cellW < 8 || cellH < 8) continue;

    final transform = i * 3 + 2 < job.transforms.length
        ? job.transforms.sublist(i * 3, i * 3 + 3)
        : const [100, 0, 0];
    final opacity = count == 1 && i == 1 ? job.mixOpacity : 100;
    final painted = _paintCell(
      buffer: buffer,
      canvasWidth: width,
      left: left,
      top: top,
      cellW: cellW,
      cellH: cellH,
      bytes: job.sources[i],
      zoom: transform[0] / 100,
      turns: transform[1],
      flip: transform[2] == 1,
      opacity: opacity,
    );
    if (!painted) continue;
    if (job.shape != 0) {
      _applyMask(
        buffer: buffer,
        canvasWidth: width,
        left: left,
        top: top,
        cellW: cellW,
        cellH: cellH,
        radius: job.radius,
        circle: job.shape == 2,
        background: job.background,
      );
    }
  }

  var canvas = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: buffer.buffer,
    numChannels: 3,
    order: img.ChannelOrder.rgb,
  );
  canvas = _applyFilter(canvas, job.filter);
  if (job.text.trim().isNotEmpty) {
    canvas = _drawCaption(canvas, job);
  }
  return img.encodeJpg(canvas, quality: 92);
}

bool _paintCell({
  required Uint8List buffer,
  required int canvasWidth,
  required int left,
  required int top,
  required int cellW,
  required int cellH,
  required Uint8List bytes,
  required double zoom,
  required int turns,
  required bool flip,
  required int opacity,
}) {
  var image = img.decodeImage(bytes);
  if (image == null) return false;
  if (image.width < 2 || image.height < 2) return false;
  if (image.hasAlpha) image = image.convert(numChannels: 3);
  image = img.bakeOrientation(image);
  if (turns % 4 != 0) image = img.copyRotate(image, angle: 90 * (turns % 4));
  if (flip) image = img.flipHorizontal(image);
  if (zoom > 1.01) {
    final cropW = math.max(2, (image.width / zoom).round());
    final cropH = math.max(2, (image.height / zoom).round());
    image = img.copyCrop(
      image,
      x: math.max(0, (image.width - cropW) ~/ 2),
      y: math.max(0, (image.height - cropH) ~/ 2),
      width: cropW,
      height: cropH,
    );
  }

  final scale = math.max(cellW / image.width, cellH / image.height);
  final scaledW = math.max(cellW, (image.width * scale).round());
  final scaledH = math.max(cellH, (image.height * scale).round());
  final fitted = img.copyResize(
    image,
    width: scaledW,
    height: scaledH,
    interpolation: img.Interpolation.cubic,
  );
  final offsetX = (scaledW - cellW) ~/ 2;
  final offsetY = (scaledH - cellH) ~/ 2;
  final pixels = fitted.getBytes(order: img.ChannelOrder.rgb);
  final stride = fitted.width * 3;

  final alpha = opacity.clamp(0, 100) / 100;
  for (var y = 0; y < cellH; y++) {
    final srcY = (y + offsetY).clamp(0, fitted.height - 1);
    final srcStart = srcY * stride + offsetX * 3;
    final dstStart = (top + y) * canvasWidth * 3 + left * 3;
    if (alpha >= 1) {
      buffer.setRange(dstStart, dstStart + cellW * 3, pixels, srcStart);
    } else if (alpha > 0) {
      for (var x = 0; x < cellW; x++) {
        final s = srcStart + x * 3;
        final d = dstStart + x * 3;
        buffer[d] = (buffer[d] * (1 - alpha) + pixels[s] * alpha).round();
        buffer[d + 1] = (buffer[d + 1] * (1 - alpha) + pixels[s + 1] * alpha).round();
        buffer[d + 2] = (buffer[d + 2] * (1 - alpha) + pixels[s + 2] * alpha).round();
      }
    }
  }
  return true;
}

void _applyMask({
  required Uint8List buffer,
  required int canvasWidth,
  required int left,
  required int top,
  required int cellW,
  required int cellH,
  required int radius,
  required bool circle,
  required int background,
}) {
  final bgR = (background >> 16) & 0xFF;
  final bgG = (background >> 8) & 0xFF;
  final bgB = background & 0xFF;
  final r = circle ? math.min(cellW, cellH) / 2 : radius.toDouble();
  final cx = cellW / 2, cy = cellH / 2;
  final r2 = math.min(r, math.min(cellW, cellH) / 2);
  for (var y = 0; y < cellH; y++) {
    for (var x = 0; x < cellW; x++) {
      var keep = true;
      if (circle) {
        final dx = (x + 0.5 - cx) / cx, dy = (y + 0.5 - cy) / cy;
        keep = dx * dx + dy * dy <= 1;
      } else if (r2 > 0) {
        final edge = math.min(math.min(x + 0.5, cellW - x - 0.5), math.min(y + 0.5, cellH - y - 0.5));
        if (edge < r2) {
          // distance to the nearest corner centre
          final cxx = x + 0.5 < r2 ? r2 : (x + 0.5 > cellW - r2 ? cellW - r2 : x + 0.5);
          final cyy = y + 0.5 < r2 ? r2 : (y + 0.5 > cellH - r2 ? cellH - r2 : y + 0.5);
          final dx = x + 0.5 - cxx, dy = y + 0.5 - cyy;
          keep = dx * dx + dy * dy <= r2 * r2;
        }
      }
      if (!keep) {
        final i = (top + y) * canvasWidth * 3 + (left + x) * 3;
        buffer[i] = bgR;
        buffer[i + 1] = bgG;
        buffer[i + 2] = bgB;
      }
    }
  }
}

img.Image _applyFilter(img.Image image, int filter) {
  switch (filter) {
    case 1:
      return img.grayscale(image);
    case 2:
      return img.sepia(image);
    case 3:
      return img.adjustColor(image, saturation: 1.4);
    case 4:
      return img.adjustColor(image, saturation: 0.75, brightness: 1.06);
    case 5:
      return img.adjustColor(image, contrast: 1.35);
    case 6:
      return img.adjustColor(img.sepia(image), contrast: 0.92, brightness: 1.03, saturation: 0.85);
    case 7:
      return img.adjustColor(image, hue: 12, saturation: 1.12);
    case 8:
      return img.adjustColor(image, hue: -12, saturation: 1.05);
    default:
      return image;
  }
}

img.Image _drawCaption(img.Image canvas, SnoopCollageJob job) {
  final text = job.text.trim();
  // captions scale with the export size so they stay readable on a 2400px canvas
  final ratio = switch (job.textSize) {
    0 => .032,
    1 => .052,
    _ => .082,
  };
  final label = _textLabel(text, img.arial48);
  if (label == null) return canvas;
  final targetH = math.max(10, (canvas.height * ratio).round());
  final factor = targetH / label.height;
  final scaled = img.copyResize(
    label,
    width: math.max(1, (label.width * factor).round()),
    height: targetH,
    interpolation: img.Interpolation.cubic,
  );
  final margin = math.max(8, job.border);
  final left = switch (job.textAlign) {
    0 || 1 => margin,
    2 => math.max(0, ((canvas.width - scaled.width) / 2).round()),
    _ => math.max(0, canvas.width - scaled.width - margin),
  };
  final top = job.textAlign == 0
      ? margin
      : math.max(0, canvas.height - scaled.height - margin);
  // soft drop shadow for legibility over bright photos
  _blendLabel(canvas, scaled, left + math.max(1, (targetH * .03).round()), top + math.max(1, (targetH * .03).round()), 0x000000, .45);
  _blendLabel(canvas, scaled, left, top, 0xFFFFFF, 1);
  return canvas;
}

/// Renders [text] as a white label on black, used as an alpha mask.
img.Image? _textLabel(String text, img.BitmapFont font) {
  var textW = 0.0;
  for (final code in text.runes) {
    textW += (font.characters[code]?.xAdvance ?? font.size).toDouble();
  }
  if (textW < 1) return null;
  final label = img.Image(width: textW.ceil() + 6, height: font.lineHeight + 6, numChannels: 3);
  img.fill(label, color: img.ColorRgb8(0, 0, 0));
  img.drawString(label, text, font: font, x: 3, y: 3, color: img.ColorRgb8(255, 255, 255));
  return label;
}

void _blendLabel(img.Image canvas, img.Image label, int left, int top, int rgb, double opacity) {
  final cr = (rgb >> 16) & 0xFF;
  final cg = (rgb >> 8) & 0xFF;
  final cb = rgb & 0xFF;
  for (var y = 0; y < label.height; y++) {
    final cy = top + y;
    if (cy < 0 || cy >= canvas.height) continue;
    for (var x = 0; x < label.width; x++) {
      final cx = left + x;
      if (cx < 0 || cx >= canvas.width) continue;
      final alpha = (label.getPixel(x, y).r / 255) * opacity;
      if (alpha <= .01) continue;
      final dst = canvas.getPixel(cx, cy);
      canvas.setPixelRgb(
        cx,
        cy,
        (dst.r * (1 - alpha) + cr * alpha).round(),
        (dst.g * (1 - alpha) + cg * alpha).round(),
        (dst.b * (1 - alpha) + cb * alpha).round(),
      );
    }
  }
}
