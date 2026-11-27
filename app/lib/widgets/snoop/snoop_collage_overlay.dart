import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aves/widgets/snoop/snoop_collage_engine.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

/// Decorative frames that wrap the whole collage.
enum SnoopFrame { none, polaroid, classic, tape, folded }

const snoopFrameNames = <String>[
  'Nenhuma',
  'Polaroid',
  'Clássica',
  'Fita adesiva',
  'Cantos dobrados',
];

const snoopFrameHints = <String>[
  'Sem moldura, só a colagem.',
  'Borda branca larga, com faixa grande embaixo.',
  'Filete branco fino em toda a volta.',
  'Três pedaços de fita segurando a foto.',
  'Cantos dobrados como papel de scrapbook.',
];

/// Sticker glyphs. They are rendered with the platform emoji font, so the
/// preview and the exported file show exactly the same artwork.
const snoopStickerGlyphs = <String>[
  '\u2764\uFE0F', '\u2B50', '\u2728', '\uD83C\uDF08', '\uD83C\uDF38', '\uD83D\uDD25',
  '\uD83C\uDF89', '\uD83C\uDF88', '\uD83C\uDF40', '\u2600\uFE0F', '\uD83C\uDF19', '\uD83E\uDD8B',
  '\uD83D\uDCAB', '\uD83C\uDF81', '\uD83D\uDCF8', '\uD83D\uDC9C', '\uD83D\uDE0D', '\uD83D\uDE02',
  '\uD83E\uDD73', '\uD83D\uDC4D', '\uD83D\uDCAC', '\uD83C\uDF55', '\u2615', '\uD83C\uDF3B',
];

class SnoopSticker {
  const SnoopSticker({
    required this.glyph,
    this.x = .5,
    this.y = .5,
    this.size = .16,
    this.rotation = 0,
  });

  /// Index into [snoopStickerGlyphs].
  final int glyph;

  /// Centre of the sticker, in 0..1 of the canvas.
  final double x;
  final double y;

  /// Font size as a fraction of the canvas width.
  final double size;

  /// Rotation in radians.
  final double rotation;

  SnoopSticker copyWith({int? glyph, double? x, double? y, double? size, double? rotation}) => SnoopSticker(
        glyph: glyph ?? this.glyph,
        x: x ?? this.x,
        y: y ?? this.y,
        size: size ?? this.size,
        rotation: rotation ?? this.rotation,
      );
}

class SnoopTextBlock {
  const SnoopTextBlock({
    required this.text,
    this.x = .5,
    this.y = .5,
    this.size = .07,
    this.color = 0xFFFFFFFF,
    this.bold = true,
    this.rotation = 0,
  });

  final String text;
  final double x;
  final double y;

  /// Font size as a fraction of the canvas height.
  final double size;

  final int color;
  final bool bold;
  final double rotation;

  SnoopTextBlock copyWith({
    String? text,
    double? x,
    double? y,
    double? size,
    int? color,
    bool? bold,
    double? rotation,
  }) =>
      SnoopTextBlock(
        text: text ?? this.text,
        x: x ?? this.x,
        y: y ?? this.y,
        size: size ?? this.size,
        color: color ?? this.color,
        bold: bold ?? this.bold,
        rotation: rotation ?? this.rotation,
      );
}

/// Everything drawn on top of the photos: frame, stickers, texts and the
/// classic caption. Positions are normalised so the preview and the 2400px
/// export use the same numbers.
class SnoopCollageOverlay {
  const SnoopCollageOverlay({
    this.frame = SnoopFrame.none,
    this.stickers = const [],
    this.texts = const [],
    this.caption = '',
    this.captionSize = 1,
    this.captionAlign = 2,
    this.margin = 0,
  });

  final SnoopFrame frame;
  final List<SnoopSticker> stickers;
  final List<SnoopTextBlock> texts;
  final String caption;
  final int captionSize;
  final int captionAlign;

  /// Spacing used by the collage, in preview pixels; only shapes the margins.
  final double margin;

  bool get isEmpty => frame == SnoopFrame.none && stickers.isEmpty && texts.isEmpty && caption.trim().isEmpty;

  SnoopCollageOverlay copyWith({
    SnoopFrame? frame,
    List<SnoopSticker>? stickers,
    List<SnoopTextBlock>? texts,
    String? caption,
    int? captionSize,
    int? captionAlign,
    double? margin,
  }) =>
      SnoopCollageOverlay(
        frame: frame ?? this.frame,
        stickers: stickers ?? this.stickers,
        texts: texts ?? this.texts,
        caption: caption ?? this.caption,
        captionSize: captionSize ?? this.captionSize,
        captionAlign: captionAlign ?? this.captionAlign,
        margin: margin ?? this.margin,
      );
}

/// What the user grabbed on the preview.
class SnoopOverlayTarget {
  const SnoopOverlayTarget({required this.isText, required this.index});

  final bool isText;
  final int index;

  @override
  bool operator ==(Object other) =>
      other is SnoopOverlayTarget && other.isText == isText && other.index == index;

  @override
  int get hashCode => Object.hash(isText, index);
}

class SnoopOverlayHit {
  const SnoopOverlayHit(this.target, this.bounds);

  final SnoopOverlayTarget target;
  final Rect bounds;
}

/// Draws the whole overlay. Used by the preview painter and by the export
/// renderer, so what the user sees is what is saved.
void paintSnoopOverlay(
  Canvas canvas,
  Size size,
  SnoopCollageOverlay overlay, {
  List<SnoopOverlayHit>? hits,
}) {
  hits?.clear();
  canvas.save();
  canvas.clipRect(Offset.zero & size);
  _paintFrame(canvas, size, overlay.frame);
  for (var i = 0; i < overlay.stickers.length; i++) {
    final sticker = overlay.stickers[i];
    final rect = _paintSticker(canvas, size, sticker);
    hits?.add(SnoopOverlayHit(SnoopOverlayTarget(isText: false, index: i), rect.inflate(size.width * .02)));
  }
  for (var i = 0; i < overlay.texts.length; i++) {
    final block = overlay.texts[i];
    final rect = _paintTextBlock(canvas, size, block);
    if (rect != null) hits?.add(SnoopOverlayHit(SnoopOverlayTarget(isText: true, index: i), rect.inflate(size.width * .01)));
  }
  _paintCaption(canvas, size, overlay);
  canvas.restore();
}

Rect _paintSticker(Canvas canvas, Size size, SnoopSticker sticker) {
  final fontSize = math.max(8.0, sticker.size * size.width);
  final painter = TextPainter(
    text: TextSpan(text: snoopStickerGlyphs[sticker.glyph.clamp(0, snoopStickerGlyphs.length - 1)], style: TextStyle(fontSize: fontSize, height: 1)),
    textDirection: TextDirection.ltr,
  )..layout();
  final centre = Offset(sticker.x * size.width, sticker.y * size.height);
  canvas.save();
  canvas.translate(centre.dx, centre.dy);
  if (sticker.rotation != 0) canvas.rotate(sticker.rotation);
  painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  canvas.restore();
  return Rect.fromCenter(center: centre, width: painter.width, height: painter.height);
}

Rect? _paintTextBlock(Canvas canvas, Size size, SnoopTextBlock block) {
  final text = block.text.trim();
  if (text.isEmpty) return null;
  final fontSize = math.max(8.0, block.size * size.height);
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: Color(block.color),
        fontSize: fontSize,
        fontWeight: block.bold ? FontWeight.w800 : FontWeight.w500,
        height: 1.12,
        shadows: [
          Shadow(blurRadius: fontSize * .22, color: const Color(0x99000000), offset: Offset(0, fontSize * .06)),
        ],
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: size.width * .92);
  final centre = Offset(block.x * size.width, block.y * size.height);
  canvas.save();
  canvas.translate(centre.dx, centre.dy);
  if (block.rotation != 0) canvas.rotate(block.rotation);
  painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  canvas.restore();
  return Rect.fromCenter(center: centre, width: painter.width, height: painter.height);
}

// ---------------------------------------------------------------- frames

void _paintFrame(Canvas canvas, Size size, SnoopFrame frame) {
  final w = size.width, h = size.height;
  switch (frame) {
    case SnoopFrame.none:
      return;
    case SnoopFrame.polaroid:
      final side = w * .05;
      final bottom = h * .15;
      final paint = Paint()..color = const Color(0xFFFDFDFB);
      final shade = Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, h - bottom),
          Offset(0, h),
          [const Color(0x14000000), const Color(0x00000000)],
        );
      canvas.drawRect(Rect.fromLTWH(0, 0, w, side), paint);
      canvas.drawRect(Rect.fromLTWH(0, 0, side, h), paint);
      canvas.drawRect(Rect.fromLTWH(w - side, 0, side, h), paint);
      canvas.drawRect(Rect.fromLTWH(0, h - bottom, w, bottom), paint);
      canvas.drawRect(Rect.fromLTWH(side, h - bottom, w - side * 2, bottom), shade);
      canvas.drawRect(
        Rect.fromLTWH(side, side, w - side * 2, h - side - bottom),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1, w * .0022)
          ..color = const Color(0x1A000000),
      );
      return;
    case SnoopFrame.classic:
      final side = w * .032;
      final paint = Paint()..color = const Color(0xFFFDFDFB);
      canvas.drawRect(Rect.fromLTWH(0, 0, w, side), paint);
      canvas.drawRect(Rect.fromLTWH(0, h - side, w, side), paint);
      canvas.drawRect(Rect.fromLTWH(0, 0, side, h), paint);
      canvas.drawRect(Rect.fromLTWH(w - side, 0, side, h), paint);
      canvas.drawRect(Rect.fromLTWH(side, side, w - side * 2, h - side * 2),
          Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, w * .003)..color = const Color(0x22000000));
      return;
    case SnoopFrame.tape:
      _tape(canvas, w, Offset(w * .16, h * .06), -.42, w * .30);
      _tape(canvas, w, Offset(w * .84, h * .05), .36, w * .30);
      _tape(canvas, w, Offset(w * .58, h * .96), .06, w * .26);
      return;
    case SnoopFrame.folded:
      _fold(canvas, w, h, topLeft: true);
      _fold(canvas, w, h, topLeft: false);
      _foldBottom(canvas, w, h);
      return;
  }
}

void _tape(Canvas canvas, double w, Offset centre, double angle, double width) {
  final rect = Rect.fromCenter(center: Offset.zero, width: width, height: width * .30);
  canvas.save();
  canvas.translate(centre.dx, centre.dy);
  canvas.rotate(angle);
  canvas.drawRect(rect, Paint()..color = const Color(0xA6EFEFEA));
  canvas.drawRect(rect.deflate(width * .012), Paint()..color = const Color(0x40FFFFFF));
  final edge = Paint()
    ..color = const Color(0x33000000)
    ..strokeWidth = math.max(1, w * .0015);
  canvas.drawLine(rect.bottomLeft, rect.bottomRight, edge);
  canvas.drawLine(rect.topRight, rect.bottomRight, edge);
  canvas.restore();
}

void _fold(Canvas canvas, double w, double h, {required bool topLeft}) {
  final k = w * .085;
  final path = Path();
  if (topLeft) {
    path
      ..moveTo(0, 0)
      ..lineTo(k, 0)
      ..lineTo(0, k)
      ..close();
  } else {
    path
      ..moveTo(w, 0)
      ..lineTo(w - k, 0)
      ..lineTo(w, k)
      ..close();
  }
  canvas.drawPath(path, Paint()..color = const Color(0xFFF4F1EA));
  final inner = Path();
  if (topLeft) {
    inner
      ..moveTo(k, 0)
      ..lineTo(0, k)
      ..lineTo(k * .42, k * .42)
      ..close();
  } else {
    inner
      ..moveTo(w - k, 0)
      ..lineTo(w, k)
      ..lineTo(w - k * .42, k * .42)
      ..close();
  }
  canvas.drawPath(inner, Paint()..color = const Color(0x1F000000));
}

void _foldBottom(Canvas canvas, double w, double h) {
  final k = w * .085;
  final path = Path()
    ..moveTo(w, h)
    ..lineTo(w - k, h)
    ..lineTo(w, h - k)
    ..close();
  canvas.drawPath(path, Paint()..color = const Color(0xFFF4F1EA));
  final inner = Path()
    ..moveTo(w - k, h)
    ..lineTo(w, h - k)
    ..lineTo(w - k * .42, h - k * .42)
    ..close();
  canvas.drawPath(inner, Paint()..color = const Color(0x1F000000));
}

// ---------------------------------------------------------------- caption

void _paintCaption(Canvas canvas, Size size, SnoopCollageOverlay overlay) {
  final text = overlay.caption.trim();
  if (text.isEmpty) return;
  final ratio = switch (overlay.captionSize) {
    0 => .040,
    1 => .060,
    _ => .092,
  };
  final fontSize = math.max(8.0, size.height * ratio);
  final onPaper = overlay.frame == SnoopFrame.polaroid && overlay.captionAlign != 0;
  final color = onPaper ? const Color(0xFF1A1A1A) : const Color(0xFFFFFFFF);
  final margin = size.width * .045 + overlay.margin;
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        height: 1.1,
        shadows: onPaper
            ? null
            : [Shadow(blurRadius: fontSize * .25, color: const Color(0xAA000000), offset: Offset(0, fontSize * .05))],
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: size.width - margin * 2);
  final left = switch (overlay.captionAlign) {
    0 || 1 => margin,
    2 => (size.width - painter.width) / 2,
    _ => size.width - painter.width - margin,
  };
  final top = overlay.captionAlign == 0 ? margin : size.height - painter.height - margin;
  painter.paint(canvas, Offset(math.max(0, left), math.max(0, top)));
}

// ---------------------------------------------------------------- export

/// Re-encodes the raw collage into the final file: the overlay is painted with
/// Skia on top of the photos, so text and stickers stay sharp.
Future<Uint8List?> renderSnoopCollageExport(
  SnoopCollagePixels pixels,
  SnoopCollageOverlay overlay, {
  required bool transparent,
}) async {
  final ui.Image base = await _decodeRgba(pixels);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final size = Size(pixels.width.toDouble(), pixels.height.toDouble());
  canvas.drawImage(base, Offset.zero, Paint()..filterQuality = FilterQuality.high);
  paintSnoopOverlay(canvas, size, overlay);
  final picture = recorder.endRecording();
  final composed = await picture.toImage(pixels.width, pixels.height);
  base.dispose();
  try {
    if (transparent) {
      final data = await composed.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    }
    final raw = await composed.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (raw == null) return null;
    return _encodeJpeg(_JpegJob(raw.buffer.asUint8List(), pixels.width, pixels.height));
  } finally {
    composed.dispose();
    picture.dispose();
  }
}

Future<ui.Image> _decodeRgba(SnoopCollagePixels pixels) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels.rgba,
    pixels.width,
    pixels.height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

class _JpegJob {
  const _JpegJob(this.rgba, this.width, this.height);

  final Uint8List rgba;
  final int width;
  final int height;
}

Uint8List? _encodeJpeg(_JpegJob job) {
  final image = img.Image.fromBytes(
    width: job.width,
    height: job.height,
    bytes: job.rgba.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(img.encodeJpg(image.convert(numChannels: 3), quality: 92));
}
// ---------------------------------------------------------------- preview

/// Interactive overlay used by the editor: drag stickers and texts, tap to
/// change them.
class SnoopCollageOverlayView extends StatefulWidget {
  const SnoopCollageOverlayView({
    super.key,
    required this.overlay,
    this.editable = true,
    this.onChanged,
    this.onTapTarget,
  });

  final SnoopCollageOverlay overlay;
  final bool editable;
  final ValueChanged<SnoopCollageOverlay>? onChanged;
  final ValueChanged<SnoopOverlayTarget>? onTapTarget;

  @override
  State<SnoopCollageOverlayView> createState() => _SnoopCollageOverlayViewState();
}

class _SnoopCollageOverlayViewState extends State<SnoopCollageOverlayView> {
  final _hits = <SnoopOverlayHit>[];
  SnoopOverlayTarget? _dragTarget;
  Offset _dragFrom = Offset.zero;
  double _startX = 0, _startY = 0;
  Size _size = Size.zero;

  SnoopOverlayTarget? _hitAt(Offset point) {
    for (final hit in _hits.reversed) {
      if (hit.bounds.contains(point)) return hit.target;
    }
    return null;
  }

  void _begin(DragStartDetails details) {
    if (!widget.editable) return;
    final target = _hitAt(details.localPosition);
    _dragTarget = target;
    if (target == null) return;
    final overlay = widget.overlay;
    if (target.isText) {
      final block = overlay.texts[target.index];
      _startX = block.x;
      _startY = block.y;
    } else {
      final sticker = overlay.stickers[target.index];
      _startX = sticker.x;
      _startY = sticker.y;
    }
    _dragFrom = details.localPosition;
  }

  void _update(DragUpdateDetails details) {
    final target = _dragTarget;
    if (target == null || _size.width <= 0 || _size.height <= 0) return;
    final dx = (details.localPosition.dx - _dragFrom.dx) / _size.width;
    final dy = (details.localPosition.dy - _dragFrom.dy) / _size.height;
    final x = (_startX + dx).clamp(.02, .98);
    final y = (_startY + dy).clamp(.02, .98);
    final overlay = widget.overlay;
    if (target.isText) {
      final texts = List<SnoopTextBlock>.from(overlay.texts);
      texts[target.index] = texts[target.index].copyWith(x: x, y: y);
      widget.onChanged?.call(overlay.copyWith(texts: texts));
    } else {
      final stickers = List<SnoopSticker>.from(overlay.stickers);
      stickers[target.index] = stickers[target.index].copyWith(x: x, y: y);
      widget.onChanged?.call(overlay.copyWith(stickers: stickers));
    }
  }

  void _longPress(LongPressStartDetails details) {
    if (!widget.editable) return;
    final target = _hitAt(details.localPosition);
    if (target != null) widget.onTapTarget?.call(target);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          // translucent on purpose: taps still reach the photo cells below,
          // dragging moves the sticker, long pressing opens its editor.
          behavior: HitTestBehavior.translucent,
          onPanStart: _begin,
          onPanUpdate: _update,
          onPanEnd: (_) => _dragTarget = null,
          onLongPressStart: _longPress,
          child: CustomPaint(
            painter: _SnoopOverlayPainter(widget.overlay, _hits),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _SnoopOverlayPainter extends CustomPainter {
  _SnoopOverlayPainter(this.overlay, this.hits);

  final SnoopCollageOverlay overlay;
  final List<SnoopOverlayHit> hits;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    paintSnoopOverlay(canvas, size, overlay, hits: hits);
  }

  @override
  bool shouldRepaint(covariant _SnoopOverlayPainter oldDelegate) => true;
}