import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aves/model/entry/entry.dart';
import 'package:aves/widgets/snoop/snoop_image_editor.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

const _violet = Color(0xFF8B5CF6);
const _cyan = Color(0xFF22D3EE);
const _dim = Color(0xFFA29BB5);

enum _Handle { move, tl, tr, bl, br, l, t, r, b }

Uint8List? _cropEncodeTask((Uint8List, int, int, int) args) {
  final (rgba, width, height, quality) = args;
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(img.encodeJpg(image, quality: quality));
}

/// Free crop / resize: drag the corners or the edges of the square to frame
/// the photo, optionally locked to one of the common aspect ratios.
class SnoopCropPage extends StatefulWidget {
  static const routeName = '/snoop_crop';

  final AvesEntry entry;

  const SnoopCropPage({super.key, required this.entry});

  @override
  State<SnoopCropPage> createState() => _SnoopCropPageState();
}

class _SnoopCropPageState extends State<SnoopCropPage> {
  static const _minSide = 44.0;
  static const _ratios = <String, double?>{
    'Nenhuma': null,
    'Original': 0,
    '1:1': 1,
    '2:3': 2 / 3,
    '3:2': 3 / 2,
    '3:4': 3 / 4,
    '4:3': 4 / 3,
    '9:16': 9 / 16,
  };

  ui.Image? _image;
  bool _loading = true;
  bool _saving = false;
  Rect _crop = Rect.zero;
  Rect _view = Rect.zero;
  double _scale = 1;
  String _ratioName = 'Nenhuma';
  _Handle? _drag;
  Rect _dragStart = Rect.zero;
  Offset _dragOrigin = Offset.zero;

  double? get _ratio {
    final value = _ratios[_ratioName];
    if (value == null) return null;
    if (value == 0) {
      final image = _image;
      if (image == null) return null;
      return image.width / image.height;
    }
    return value;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bytes = await readSnoopEntryBytes(widget.entry);
      if (bytes == null) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      if (!mounted) return;
      final image = frame.image;
      setState(() {
        _image = image;
        _crop = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _layoutImage(Size available) {
    final image = _image;
    if (image == null) return;
    final iw = image.width.toDouble(), ih = image.height.toDouble();
    final scale = math.min(available.width / iw, available.height / ih);
    final w = iw * scale, h = ih * scale;
    _scale = scale;
    _view = Rect.fromLTWH((available.width - w) / 2, (available.height - h) / 2, w, h);
  }

  Rect _toDisplay(Rect r) => Rect.fromLTWH(
    _view.left + r.left * _scale,
    _view.top + r.top * _scale,
    r.width * _scale,
    r.height * _scale,
  );

  void _applyRatio(String name) {
    final image = _image;
    if (image == null) return;
    setState(() => _ratioName = name);
    final ratio = _ratio;
    if (ratio == null || ratio <= 0) return;
    final crop = _crop;
    var w = crop.width;
    var h = crop.height;
    if (w / h > ratio) {
      w = h * ratio;
    } else {
      h = w / ratio;
    }
    var left = crop.center.dx - w / 2;
    var top = crop.center.dy - h / 2;
    left = left.clamp(0, math.max(0, image.width - w));
    top = top.clamp(0, math.max(0, image.height - h));
    setState(() => _crop = Rect.fromLTWH(left, top, w, h));
  }

  _Handle? _hitTest(Offset local) {
    final crop = _toDisplay(_crop);
    const reach = 34.0;
    final corners = <_Handle, Offset>{
      _Handle.tl: crop.topLeft,
      _Handle.tr: crop.topRight,
      _Handle.bl: crop.bottomLeft,
      _Handle.br: crop.bottomRight,
    };
    for (final entry in corners.entries) {
      if ((local - entry.value).distance <= reach) return entry.key;
    }
    final locked = _ratio != null;
    if (!locked) {
      final edges = <_Handle, Offset>{
        _Handle.l: Offset(crop.left, crop.center.dy),
        _Handle.r: Offset(crop.right, crop.center.dy),
        _Handle.t: Offset(crop.center.dx, crop.top),
        _Handle.b: Offset(crop.center.dx, crop.bottom),
      };
      for (final entry in edges.entries) {
        if ((local - entry.value).distance <= reach) return entry.key;
      }
    }
    if (crop.contains(local)) return _Handle.move;
    return null;
  }

  Offset _toImage(Offset local) => Offset((local.dx - _view.left) / _scale, (local.dy - _view.top) / _scale);

  void _onPanStart(DragStartDetails details) {
    _drag = _hitTest(details.localPosition);
    _dragStart = _crop;
    _dragOrigin = _toImage(details.localPosition);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final handle = _drag;
    final image = _image;
    if (handle == null || image == null) return;
    final point = _toImage(details.localPosition);
    final delta = point - _dragOrigin;
    final iw = image.width.toDouble(), ih = image.height.toDouble();
    final start = _dragStart;
    final minSize = math.max(_minSide / _scale, 16.0);
    final ratio = _ratio;

    if (handle == _Handle.move) {
      var left = start.left + delta.dx;
      var top = start.top + delta.dy;
      left = left.clamp(0, math.max(0, iw - start.width));
      top = top.clamp(0, math.max(0, ih - start.height));
      setState(() => _crop = Rect.fromLTWH(left, top, start.width, start.height));
      return;
    }

    var left = start.left, top = start.top, right = start.right, bottom = start.bottom;
    switch (handle) {
      case _Handle.tl:
        left = (start.left + delta.dx).clamp(0, start.right - minSize);
        top = (start.top + delta.dy).clamp(0, start.bottom - minSize);
      case _Handle.tr:
        right = (start.right + delta.dx).clamp(start.left + minSize, iw);
        top = (start.top + delta.dy).clamp(0, start.bottom - minSize);
      case _Handle.bl:
        left = (start.left + delta.dx).clamp(0, start.right - minSize);
        bottom = (start.bottom + delta.dy).clamp(start.top + minSize, ih);
      case _Handle.br:
        right = (start.right + delta.dx).clamp(start.left + minSize, iw);
        bottom = (start.bottom + delta.dy).clamp(start.top + minSize, ih);
      case _Handle.l:
        left = (start.left + delta.dx).clamp(0, start.right - minSize);
      case _Handle.r:
        right = (start.right + delta.dx).clamp(start.left + minSize, iw);
      case _Handle.t:
        top = (start.top + delta.dy).clamp(0, start.bottom - minSize);
      case _Handle.b:
        bottom = (start.bottom + delta.dy).clamp(start.top + minSize, ih);
      case _Handle.move:
        return;
    }

    var rect = Rect.fromLTRB(left, top, right, bottom);
    if (ratio != null) {
      rect = _withRatio(rect, handle, ratio, iw, ih, minSize);
    }
    setState(() => _crop = rect);
  }

  Rect _withRatio(Rect rect, _Handle handle, double ratio, double iw, double ih, double minSize) {
    final start = _dragStart;
    // Anchor is the corner/edge kept still by the drag.
    final anchor = switch (handle) {
      _Handle.tl => start.bottomRight,
      _Handle.tr => start.bottomLeft,
      _Handle.bl => start.topRight,
      _Handle.br => start.topLeft,
      _Handle.l => start.topRight,
      _Handle.r => start.topLeft,
      _Handle.t => start.bottomRight,
      _Handle.b => start.topRight,
      _Handle.move => start.center,
    };
    var w = (rect.right - anchor.dx).abs();
    var h = (rect.bottom - anchor.dy).abs();
    if (w < minSize) w = minSize;
    if (h < minSize) h = minSize;
    if (w / h > ratio) {
      w = h * ratio;
    } else {
      h = w / ratio;
    }
    w = math.min(w, iw);
    h = math.min(h, ih);
    if (w / h > ratio) {
      w = h * ratio;
    } else {
      h = w / ratio;
    }
    final signX = rect.center.dx >= anchor.dx ? 1.0 : -1.0;
    final signY = rect.center.dy >= anchor.dy ? 1.0 : -1.0;
    var left = signX > 0 ? anchor.dx : anchor.dx - w;
    var top = signY > 0 ? anchor.dy : anchor.dy - h;
    if (left < 0) left = 0;
    if (top < 0) top = 0;
    if (left + w > iw) left = iw - w;
    if (top + h > ih) top = ih - h;
    return Rect.fromLTWH(left, top, w, h);
  }

  void _onPanEnd(DragEndDetails details) => _drag = null;

  void _reset() {
    final image = _image;
    if (image == null) return;
    setState(() {
      _ratioName = 'Nenhuma';
      _crop = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    });
  }

  Future<void> _save() async {
    final image = _image;
    if (image == null || _saving) return;
    setState(() => _saving = true);
    try {
      final src = Rect.fromLTWH(
        _crop.left.roundToDouble(),
        _crop.top.roundToDouble(),
        math.max(1, _crop.width.roundToDouble()),
        math.max(1, _crop.height.roundToDouble()),
      );
      final width = src.width.round();
      final height = src.height.round();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawImageRect(
        image,
        src,
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = recorder.endRecording();
      final cropped = await picture.toImage(width, height);
      final data = await cropped.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) throw StateError('no pixels');
      final rgba = data.buffer.asUint8List();
      final jpeg = await compute(_cropEncodeTask, (rgba, width, height, 92));
      if (jpeg == null) throw StateError('no jpeg');
      final basename = '${widget.entry.bestTitle ?? 'foto'}_${width}x$height';
      final ok = await saveSnoopImage(widget.entry, basename: basename, bytes: jpeg);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível salvar')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Falha ao salvar: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openPercentage() async {
    final result = await showDialog<(double, int)>(
      context: context,
      builder: (context) => SnoopResizeDialog(width: widget.entry.width, height: widget.entry.height),
    );
    if (result == null || !mounted) return;
    final (scale, quality) = result;
    setState(() => _saving = true);
    try {
      final bytes = await resizeSnoopImage(widget.entry, scale: scale, quality: quality);
      if (bytes == null) throw StateError('no bytes');
      final width = math.max(1, (widget.entry.width * scale).round());
      final height = math.max(1, (widget.entry.height * scale).round());
      final basename = '${widget.entry.bestTitle ?? 'foto'}_${width}x$height';
      final ok = await saveSnoopImage(widget.entry, basename: basename, bytes: bytes);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível salvar')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Tamanho'),
        actions: [
          IconButton(
            tooltip: 'Redimensionar por porcentagem',
            onPressed: _loading || _saving ? null : _openPercentage,
            icon: const Icon(Icons.percent_rounded),
          ),
          IconButton(
            tooltip: 'Reverter',
            onPressed: _loading || _saving ? null : _reset,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
          TextButton(
            onPressed: _loading || _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Salvar', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _image == null
              ? const Center(child: Text('Não foi possível abrir a foto', style: TextStyle(color: Colors.white70)))
              : Column(
                  children: [
                    Expanded(child: _buildStage()),
                    _buildControls(),
                  ],
                ),
    );
  }

  Widget _buildStage() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        _layoutImage(size);
        final crop = _toDisplay(_crop);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: _onPanStart,
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: _view,
                child: RawImage(image: _image, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
              ),
              Positioned.fill(
                child: CustomPaint(painter: _CropOverlayPainter(crop: crop)),
              ),
              Positioned(
                left: crop.left.clamp(0.0, math.max(0.0, size.width - 150)),
                top: math.max(0, crop.top - 34),
                child: _SizeBadge(
                  width: (_crop.width).round(),
                  height: (_crop.height).round(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildControls() {
    return Container(
      color: const Color(0xFF14141B),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _ratios.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final name = _ratios.keys.elementAt(index);
                  final selected = name == _ratioName;
                  return GestureDetector(
                    onTap: () => _applyRatio(name),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? _violet : const Color(0xFF22222C),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        name,
                        style: TextStyle(color: selected ? Colors.white : Colors.white70, fontSize: 13),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.open_with_rounded, size: 14, color: _dim),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Arraste os cantos do quadrado para ajustar o tamanho; com uma proporção escolhida, os cantos mantêm o formato.',
                    style: TextStyle(color: _dim, fontSize: 11, height: 1.3),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${(_crop.width).round()} × ${(_crop.height).round()} px',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
                TextButton.icon(
                  onPressed: _loading || _saving ? null : _reset,
                  icon: const Icon(Icons.crop_free_rounded, size: 18),
                  label: const Text('Tudo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SizeBadge extends StatelessWidget {
  const _SizeBadge({required this.width, required this.height});

  final int width, height;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('$width × $height', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _CropOverlayPainter extends CustomPainter {
  const _CropOverlayPainter({required this.crop});

  final Rect crop;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Path()
      ..addRect(Offset.zero & size)
      ..addRect(crop)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: .55));

    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .25)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final dx = crop.left + crop.width * i / 3;
      final dy = crop.top + crop.height * i / 3;
      canvas.drawLine(Offset(dx, crop.top), Offset(dx, crop.bottom), grid);
      canvas.drawLine(Offset(crop.left, dy), Offset(crop.right, dy), grid);
    }

    canvas.drawRect(
      crop,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: .9),
    );

    final bracket = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = _violet;
    const len = 20.0;
    final corners = [crop.topLeft, crop.topRight, crop.bottomLeft, crop.bottomRight];
    for (final corner in corners) {
      final sx = corner.dx == crop.left ? 1.0 : -1.0;
      final sy = corner.dy == crop.top ? 1.0 : -1.0;
      canvas.drawLine(corner, corner + Offset(len * sx, 0), bracket);
      canvas.drawLine(corner, corner + Offset(0, len * sy), bracket);
    }

    final dot = Paint()..color = _cyan;
    for (final corner in corners) {
      canvas.drawCircle(corner, 3, dot);
    }
    canvas.drawCircle(Offset(crop.center.dx, crop.top), 3, dot);
    canvas.drawCircle(Offset(crop.center.dx, crop.bottom), 3, dot);
    canvas.drawCircle(Offset(crop.left, crop.center.dy), 3, dot);
    canvas.drawCircle(Offset(crop.right, crop.center.dy), 3, dot);
  }

  @override
  bool shouldRepaint(_CropOverlayPainter oldDelegate) => oldDelegate.crop != crop;
}
