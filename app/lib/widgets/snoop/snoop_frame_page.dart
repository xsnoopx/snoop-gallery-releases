import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:aves/model/entry/entry.dart';
import 'package:aves/widgets/snoop/snoop_collage_overlay.dart';
import 'package:aves/widgets/snoop/snoop_image_editor.dart';
import 'package:material_ui/material_ui.dart';

/// Snoop Gallery: wraps single photos in the same decorative frames used by
/// collages, with an optional caption in the paper band.
class SnoopFramePage extends StatefulWidget {
  const SnoopFramePage({super.key, required this.entries});

  final List<AvesEntry> entries;

  static const routeName = 'snoop-frame';

  @override
  State<SnoopFramePage> createState() => _SnoopFramePageState();
}

class _SnoopFramePageState extends State<SnoopFramePage> {
  var _frame = SnoopFrame.polaroid;
  var _groupIndex = 0;
  var _caption = '';
  var _loading = true;
  var _saving = false;
  var _imageIndex = 0;
  final _images = <ui.Image>[];
  final _bytes = <Uint8List>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final image in _images) {
      image.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    for (final entry in widget.entries) {
      final bytes = await readSnoopEntryBytes(entry);
      if (bytes == null) continue;
      _bytes.add(bytes);
      final image = await _decode(bytes);
      if (image != null) _images.add(image);
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  /// Full resolution decode, used only by the export.
  Future<ui.Image?> _decodeFull(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  Future<ui.Image?> _decode(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1400);
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  double get _aspect {
    if (_imageIndex >= _images.length) return 1;
    final image = _images[_imageIndex];
    final size = snoopFramedCanvasSize(image.width.toDouble(), image.height.toDouble(), _frame, 1000);
    return size.width / size.height;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    var saved = 0;
    try {
      for (var i = 0; i < widget.entries.length; i++) {
        final bytes = i < _bytes.length ? _bytes[i] : null;
        if (bytes == null) continue;
        final original = await _decodeFull(bytes);
        if (original == null) continue;
        final iw = original.width.toDouble(), ih = original.height.toDouble();
        final longSide = math.min(3200.0, math.max(1200.0, math.max(original.width, original.height).toDouble()));
        final size = snoopFramedCanvasSize(iw, ih, _frame, longSide);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        paintFramedPhoto(canvas, size, _frame, original, caption: _caption);
        final picture = recorder.endRecording();
        final composed = await picture.toImage(size.width.round(), size.height.round());
        final encoded = await encodeSnoopUiImage(composed);
        composed.dispose();
        picture.dispose();
        original.dispose();
        if (encoded == null || !mounted) continue;
        final ok = await saveSnoopImage(widget.entries[i], basename: _frameBasename(), bytes: encoded);
        if (ok) saved++;
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Falha ao aplicar a moldura: $error')));
      }
      if (mounted) setState(() => _saving = false);
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível salvar a moldura')));
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.entries.length > 1 ? 'Moldura (${widget.entries.length})' : 'Moldura'),
        actions: [
          TextButton(
            onPressed: _loading || _saving || _images.isEmpty ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Salvar', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _images.isEmpty
              ? const Center(child: Text('Não foi possível abrir a foto', style: TextStyle(color: Colors.white70)))
              : Column(
                  children: [
                    Expanded(child: _buildPreview()),
                    _buildControls(),
                  ],
                ),
    );
  }

  void _openFullPreview() {
    if (_images.isEmpty) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, animation, secondary) => _FullPreviewPage(
          image: _images[_imageIndex],
          frame: _frame,
          caption: _caption,
          aspect: _aspect,
        ),
        transitionsBuilder: (context, animation, secondary, child) => FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  Widget _buildPreview() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = math.max(1.0, constraints.maxWidth - 32);
        final maxHeight = math.max(1.0, constraints.maxHeight - 32);
        var width = maxWidth;
        var height = width / _aspect;
        if (height > maxHeight) {
          height = maxHeight;
          width = height * _aspect;
        }
        return Column(
          children: [
            Expanded(
              child: Center(
                child: GestureDetector(
                  onTap: _openFullPreview,
                  child: Container(
                    width: width,
                    height: height,
                    decoration: BoxDecoration(
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .55), blurRadius: 24, spreadRadius: 2)],
                    ),
                    child: ClipRect(
                      child: CustomPaint(
                        painter: _FramedPhotoPainter(
                          image: _images[_imageIndex],
                          frame: _frame,
                          caption: _caption,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.zoom_out_map, size: 13, color: Colors.white38),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Toque na foto para ver de perto · ${snoopFrameHint(_frame)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white54, fontSize: 11, height: 1.25),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildControls() {
    return Container(
      color: const Color(0xFF14141B),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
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
                itemCount: snoopFrameGroups.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final selected = index == _groupIndex;
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _groupIndex = index),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? const Color(0xFF8B5CF6) : const Color(0xFF22222C),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        snoopFrameGroups[index].name,
                        style: TextStyle(color: selected ? Colors.white : Colors.white70, fontSize: 13),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: snoopFrameGroups[_groupIndex].frames.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final frame = snoopFrameGroups[_groupIndex].frames[index];
                  return GestureDetector(
                    onTap: () => setState(() => _frame = frame),
                    child: Column(
                      children: [
                        SnoopFrameThumb(frame: frame, size: 76, image: _images[_imageIndex], selected: _frame == frame),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 76,
                          child: Text(
                            snoopFrameName(frame),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70, fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              onChanged: (value) => setState(() => _caption = value),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Legenda na faixa (opcional)',
                hintStyle: TextStyle(color: Colors.white38, fontSize: 13),
                prefixIcon: Icon(Icons.text_fields, size: 18),
                border: OutlineInputBorder(),
              ),
            ),
            if (widget.entries.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: _imageIndex == 0 ? null : () => setState(() => _imageIndex--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text('Foto ${_imageIndex + 1} de ${_images.length}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    IconButton(
                      onPressed: _imageIndex >= _images.length - 1 ? null : () => setState(() => _imageIndex++),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FramedPhotoPainter extends CustomPainter {
  const _FramedPhotoPainter({required this.image, required this.frame, required this.caption});

  final ui.Image image;
  final SnoopFrame frame;
  final String caption;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    paintFramedPhoto(canvas, size, frame, image, caption: caption);
  }

  @override
  bool shouldRepaint(_FramedPhotoPainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.frame != frame || oldDelegate.caption != caption;
}

/// Zoomable, full screen view of the framed photo, so the frame can be judged
/// before it is applied.
class _FullPreviewPage extends StatelessWidget {
  const _FullPreviewPage({required this.image, required this.frame, required this.caption, required this.aspect});

  final ui.Image image;
  final SnoopFrame frame;
  final String caption;
  final double aspect;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(snoopFrameName(frame), style: const TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        child: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(
            child: AspectRatio(
              aspectRatio: aspect <= 0 ? 1 : aspect,
              child: CustomPaint(painter: _FramedPhotoPainter(image: image, frame: frame, caption: caption)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Human readable file name, e.g. `Snoop_Moldura_2026-11-27_173245`.
String _frameBasename([DateTime? now]) {
  final stamp = now ?? DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final date = '${stamp.year}-${two(stamp.month)}-${two(stamp.day)}';
  final time = '${two(stamp.hour)}${two(stamp.minute)}${two(stamp.second)}';
  return 'Snoop_Moldura_${date}_$time';
}
