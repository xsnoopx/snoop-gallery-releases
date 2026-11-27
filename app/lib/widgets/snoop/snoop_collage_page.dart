import 'dart:math' as math;
import 'dart:typed_data';

import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/images.dart';
import 'package:aves/widgets/snoop/snoop_image_editor.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

/// Snoop Gallery: magazine style photo collage.
///
/// Templates are lists of fractional rectangles (x, y, width, height) so the
/// same layout drives the interactive preview and the exported JPEG.
class SnoopCollageTemplate {
  const SnoopCollageTemplate(this.rects);

  final List<double> rects;

  int get cellCount => rects.length ~/ 4;

  Rect rectAt(int index) => Rect.fromLTWH(rects[index * 4], rects[index * 4 + 1], rects[index * 4 + 2], rects[index * 4 + 3]);
}

const snoopCollageTemplates = <SnoopCollageTemplate>[
  // 2 x 2
  SnoopCollageTemplate([0, 0, .5, .5, .5, 0, .5, .5, 0, .5, .5, .5, .5, .5, .5, .5]),
  // 1 big + 2
  SnoopCollageTemplate([0, 0, 1, .62, 0, .62, .5, .38, .5, .62, .5, .38]),
  // 3 columns
  SnoopCollageTemplate([0, 0, .3333, 1, .3333, 0, .3334, 1, .6667, 0, .3333, 1]),
  // big left + 3 right
  SnoopCollageTemplate([0, 0, .6, 1, .6, 0, .4, .3333, .6, .3333, .4, .3333, .6, .6667, .4, .3333]),
  // 3 x 2
  SnoopCollageTemplate([0, 0, .3333, .5, .3333, 0, .3334, .5, .6667, 0, .3333, .5, 0, .5, .3333, .5, .3333, .5, .3334, .5, .6667, .5, .3333, .5]),
  // 1 top + 3 bottom
  SnoopCollageTemplate([0, 0, 1, .55, 0, .55, .3333, .45, .3333, .55, .3334, .45, .6667, .55, .3333, .45]),
  // mosaic
  SnoopCollageTemplate([
    0, 0, .25, .28, .25, 0, .5, .28, .75, 0, .25, .14, .75, .14, .25, .14,
    0, .28, .25, .44, .25, .28, .5, .44, .75, .28, .25, .44,
    0, .72, .25, .28, .25, .72, .5, .28, .75, .72, .25, .28,
  ]),
  // 2 x 3
  SnoopCollageTemplate([0, 0, .5, .3333, .5, 0, .5, .3333, 0, .3333, .5, .3334, .5, .3333, .5, .3334, 0, .6667, .5, .3333, .5, .6667, .5, .3333]),
];

const _aspects = <(String, double)>[
  ('1:1', 1),
  ('4:5', .8),
  ('3:4', .75),
  ('9:16', 9 / 16),
  ('16:9', 16 / 9),
  ('4:3', 4 / 3),
];

const _backgrounds = <(String, int)>[
  ('Preto', 0x000000),
  ('Grafite', 0x16161E),
  ('Branco', 0xFFFFFF),
];

img.Image _cover(img.Image src, int width, int height) {
  final scale = math.max(width / src.width, height / src.height);
  final resized = img.copyResize(
    src,
    width: math.max(1, (src.width * scale).round()),
    height: math.max(1, (src.height * scale).round()),
    interpolation: img.Interpolation.cubic,
  );
  return img.copyCrop(
    resized,
    x: (resized.width - width) ~/ 2,
    y: (resized.height - height) ~/ 2,
    width: width,
    height: height,
  );
}

Uint8List? _collageTask((List<Uint8List>, List<double>, double, int, int, int) args) {
  final (sources, rects, aspect, border, background, longSide) = args;
  if (sources.isEmpty || rects.length < 4) return null;
  final width = longSide;
  final height = math.max(1, (width / aspect).round());
  // Paint the canvas background row by row, then blit each cell straight into the
  // RGB buffer. Copying raw rows avoids img.compositeImage, which mangles images
  // when the pasted region differs in size from the source.
  final buffer = Uint8List(width * height * 3);
  final bgRed = (background >> 16) & 0xFF;
  final bgGreen = (background >> 8) & 0xFF;
  final bgBlue = background & 0xFF;
  final backgroundRow = Uint8List(width * 3);
  for (var x = 0; x < width; x++) {
    backgroundRow[x * 3] = bgRed;
    backgroundRow[x * 3 + 1] = bgGreen;
    backgroundRow[x * 3 + 2] = bgBlue;
  }
  for (var y = 0; y < height; y++) {
    buffer.setRange(y * width * 3, (y + 1) * width * 3, backgroundRow);
  }
  final inset = (border / 2).round();
  final count = math.min(sources.length, rects.length ~/ 4);
  for (var i = 0; i < count; i++) {
    final decoded = img.decodeImage(sources[i]);
    if (decoded == null) continue;
    final left = (rects[i * 4] * width).round() + inset;
    final top = (rects[i * 4 + 1] * height).round() + inset;
    final cellW = (rects[i * 4 + 2] * width).round() - inset * 2;
    final cellH = (rects[i * 4 + 3] * height).round() - inset * 2;
    if (cellW < 8 || cellH < 8) continue;
    final fitted = _cover(img.bakeOrientation(decoded), cellW, cellH).convert(format: img.Format.uint8, numChannels: 3);
    final pixels = fitted.getBytes(order: img.ChannelOrder.rgb);
    for (var y = 0; y < cellH; y++) {
      final dstRow = (top + y) * width * 3;
      final srcRow = y * cellW * 3;
      buffer.setRange(dstRow + left * 3, dstRow + (left + cellW) * 3, pixels, srcRow);
    }
  }
  final canvas = img.Image.fromBytes(width: width, height: height, bytes: buffer.buffer, numChannels: 3, order: img.ChannelOrder.rgb);
  return Uint8List.fromList(img.encodeJpg(canvas, quality: 92));
}

class SnoopCollagePage extends StatefulWidget {
  const SnoopCollagePage({super.key, required this.entries, this.available});

  final List<AvesEntry> entries;

  /// Every image of the current collection, used by the "Adicionar" tool.
  final List<AvesEntry>? available;

  static const routeName = 'snoop-collage';

  @override
  State<SnoopCollagePage> createState() => _SnoopCollagePageState();
}

class _SnoopCollagePageState extends State<SnoopCollagePage> {
  final _entries = <AvesEntry>[];
  final _available = <AvesEntry>[];
  final _bytes = <String, Uint8List>{};
  var _templateIndex = 0;
  var _border = 12.0;
  var _aspect = 1.0;
  var _background = 0x000000;
  var _loading = true;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _entries.addAll(widget.entries);
    final available = widget.available;
    if (available != null) {
      final known = _entries.map((entry) => entry.uri).toSet();
      _available.addAll(available.where((entry) => !known.contains(entry.uri)));
    }
    _load();
  }

  Future<void> _load() async {
    final loaded = <String, Uint8List>{};
    for (final entry in _entries) {
      final bytes = await readSnoopEntryBytes(entry);
      if (bytes != null) loaded[entry.uri] = bytes;
    }
    if (!mounted) return;
    setState(() {
      _bytes.addAll(loaded);
      _loading = false;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final template = snoopCollageTemplates[_templateIndex];
    final sources = [for (final entry in _entries) if (_bytes[entry.uri] != null) _bytes[entry.uri]!];
    var ok = false;
    Object? failure;
    try {
      final result = await compute(_collageTask, (sources, template.rects, _aspect, _border.round() * 3, _background, 2400));
      if (result != null && _entries.isNotEmpty) {
        ok = await saveSnoopImage(_entries.first, basename: 'snoop_colagem_${DateTime.now().millisecondsSinceEpoch}', bytes: result);
      }
    } catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (failure != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Falha ao criar a colagem: $failure')));
      return;
    }
    Navigator.of(context).pop(ok);
  }

  @override
  Widget build(BuildContext context) {
    final template = snoopCollageTemplates[_templateIndex];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Colagem'),
        actions: [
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
          : Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, outer) {
                      final maxWidth = math.max(1.0, outer.maxWidth - 24);
                      final maxHeight = math.max(1.0, outer.maxHeight - 24);
                      var width = maxWidth;
                      var height = width / _aspect;
                      if (height > maxHeight) {
                        height = maxHeight;
                        width = height * _aspect;
                      }
                      final size = Size(width, height);
                      return Center(
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: ColoredBox(
                            color: Color(0xFF000000 | _background),
                            child: Stack(
                              fit: StackFit.expand,
                              clipBehavior: Clip.hardEdge,
                              children: [
                                for (var i = 0; i < template.cellCount; i++) _buildCell(i, template.rectAt(i), size),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                _buildTemplates(),
                _buildTools(),
              ],
            ),
    );
  }

  Widget _buildCell(int index, Rect rect, Size size) {
    final inset = _border / 2;
    final left = rect.left * size.width + inset;
    final top = rect.top * size.height + inset;
    final width = math.max(1.0, rect.width * size.width - inset * 2);
    final height = math.max(1.0, rect.height * size.height - inset * 2);
    final bytes = index < _entries.length ? _bytes[_entries[index].uri] : null;
    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: ClipRect(
        child: bytes == null
            ? const ColoredBox(
                color: Color(0xFF1A1A22),
                child: Center(child: Icon(Icons.add_photo_alternate_outlined, color: Colors.white24, size: 26)),
              )
            : Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: 900,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
      ),
    );
  }

  Widget _buildTemplates() {
    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: snoopCollageTemplates.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final selected = index == _templateIndex;
          return GestureDetector(
            onTap: () => setState(() => _templateIndex = index),
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: selected ? const Color(0xFF8B5CF6) : Colors.white24, width: selected ? 2 : 1),
              ),
              padding: const EdgeInsets.all(6),
              child: CustomPaint(painter: _TemplatePainter(snoopCollageTemplates[index], selected)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTools() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _tool(Icons.border_style, 'Borda', _pickBorder),
            _tool(Icons.aspect_ratio, 'Proporção', _pickAspect),
            _tool(Icons.format_color_fill, 'Fundo', _pickBackground),
            _tool(Icons.add_photo_alternate_outlined, 'Adicionar', _addPhotos),
          ],
        ),
      ),
    );
  }

  Widget _tool(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Future<void> _addPhotos() async {
    final candidates = [for (final entry in _available) if (!_entries.contains(entry)) entry];
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhuma outra foto para adicionar')),
      );
      return;
    }
    final picked = <AvesEntry>[];
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .6,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Adicionar fotos', style: TextStyle(color: Colors.white, fontSize: 16)),
                      ),
                      TextButton(
                        onPressed: picked.isEmpty ? null : () => Navigator.of(sheetContext).pop(),
                        child: Text(picked.isEmpty ? 'Adicionar' : 'Adicionar (${picked.length})'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 4, crossAxisSpacing: 4),
                    itemCount: candidates.length,
                    itemBuilder: (context, index) {
                      final entry = candidates[index];
                      final selected = picked.contains(entry);
                      return GestureDetector(
                        onTap: () => setSheetState(() {
                          if (selected) {
                            picked.remove(entry);
                          } else {
                            picked.add(entry);
                          }
                        }),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image(image: entry.getThumbnail(extent: 120), fit: BoxFit.cover, gaplessPlayback: true),
                            if (selected) ...[
                              Container(color: const Color(0x668B5CF6)),
                              const Align(
                                alignment: Alignment.topRight,
                                child: Padding(
                                  padding: EdgeInsets.all(2),
                                  child: Icon(Icons.check_circle, color: Colors.white, size: 18),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked.isEmpty || !mounted) return;
    final loaded = <String, Uint8List>{};
    final added = <AvesEntry>[];
    for (final entry in picked) {
      final bytes = await readSnoopEntryBytes(entry);
      if (bytes != null) {
        loaded[entry.uri] = bytes;
        added.add(entry);
      }
    }
    if (!mounted) return;
    setState(() {
      _entries.addAll(added);
      _bytes.addAll(loaded);
    });
  }

  Future<void> _pickBorder() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Borda: ${_border.round()} px', style: const TextStyle(color: Colors.white)),
              Slider(
                value: _border,
                min: 0,
                max: 40,
                divisions: 20,
                onChanged: (v) {
                  setSheetState(() {});
                  setState(() => _border = v);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAspect() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (label, ratio) in _aspects)
                ChoiceChip(
                  label: Text(label),
                  selected: _aspect == ratio,
                  onSelected: (_) {
                    setState(() => _aspect = ratio);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickBackground() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Wrap(
            spacing: 10,
            children: [
              for (final (label, color) in _backgrounds)
                ChoiceChip(
                  label: Text(label),
                  selected: _background == color,
                  onSelected: (_) {
                    setState(() => _background = color);
                    Navigator.of(context).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplatePainter extends CustomPainter {
  const _TemplatePainter(this.template, this.selected);

  final SnoopCollageTemplate template;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = selected ? const Color(0xFF8B5CF6) : Colors.white70;
    for (var i = 0; i < template.cellCount; i++) {
      final rect = template.rectAt(i);
      canvas.drawRect(
        Rect.fromLTWH(rect.left * size.width, rect.top * size.height, rect.width * size.width - 1.2, rect.height * size.height - 1.2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_TemplatePainter oldDelegate) => oldDelegate.selected != selected || oldDelegate.template != template;
}