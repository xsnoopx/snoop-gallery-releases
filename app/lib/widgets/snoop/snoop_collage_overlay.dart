import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aves/widgets/snoop/snoop_collage_engine.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:aves/widgets/snoop/snoop_emojis.dart';
import 'package:aves/widgets/snoop/snoop_frames.dart';
export 'package:aves/widgets/snoop/snoop_emojis.dart';
export 'package:aves/widgets/snoop/snoop_frames.dart';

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
  paintSnoopFrame(canvas, size, overlay.frame);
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
    return await encodeSnoopUiImage(composed, png: transparent);
  } finally {
    composed.dispose();
    picture.dispose();
  }
}

/// PNG for transparent artwork, high quality JPEG otherwise.
Future<Uint8List?> encodeSnoopUiImage(ui.Image image, {bool png = false}) async {
  if (png) {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }
  final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (raw == null) return null;
  return _encodeJpeg(_JpegJob(raw.buffer.asUint8List(), image.width, image.height));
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
    this.onBackgroundScaleStart,
    this.onBackgroundScaleUpdate,
    this.onBackgroundScaleEnd,
  });

  final SnoopCollageOverlay overlay;
  final bool editable;
  final ValueChanged<SnoopCollageOverlay>? onChanged;
  final ValueChanged<SnoopOverlayTarget>? onTapTarget;

  /// Gestures that start outside every sticker and text belong to the photos
  /// below, so the collage page pans and zooms the cells with them.
  final ValueChanged<Offset>? onBackgroundScaleStart;
  final ValueChanged<ScaleUpdateDetails>? onBackgroundScaleUpdate;
  final VoidCallback? onBackgroundScaleEnd;

  @override
  State<SnoopCollageOverlayView> createState() => _SnoopCollageOverlayViewState();
}

class _SnoopCollageOverlayViewState extends State<SnoopCollageOverlayView> {
  final _hits = <SnoopOverlayHit>[];
  SnoopOverlayTarget? _dragTarget;
  double _dragX = 0, _dragY = 0;
  Size _size = Size.zero;

  SnoopOverlayTarget? _hitAt(Offset point) {
    for (final hit in _hits.reversed) {
      if (hit.bounds.contains(point)) return hit.target;
    }
    return null;
  }

  void _begin(ScaleStartDetails details) {
    final target = widget.editable ? _hitAt(details.localFocalPoint) : null;
    _dragTarget = target;
    if (target == null) {
      widget.onBackgroundScaleStart?.call(details.localFocalPoint);
      return;
    }
    final overlay = widget.overlay;
    if (target.isText) {
      final block = overlay.texts[target.index];
      _dragX = block.x;
      _dragY = block.y;
    } else {
      final sticker = overlay.stickers[target.index];
      _dragX = sticker.x;
      _dragY = sticker.y;
    }
  }

  void _update(ScaleUpdateDetails details) {
    final target = _dragTarget;
    if (target == null) {
      widget.onBackgroundScaleUpdate?.call(details);
      return;
    }
    if (_size.width <= 0 || _size.height <= 0) return;
    final dx = details.focalPointDelta.dx / _size.width;
    final dy = details.focalPointDelta.dy / _size.height;
    final x = (_dragX + dx).clamp(.02, .98);
    final y = (_dragY + dy).clamp(.02, .98);
    _dragX = x;
    _dragY = y;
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
          onScaleStart: _begin,
          onScaleUpdate: _update,
          onScaleEnd: (_) {
            _dragTarget = null;
            widget.onBackgroundScaleEnd?.call();
          },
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