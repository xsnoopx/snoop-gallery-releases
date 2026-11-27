import 'dart:math' as math;
import 'dart:typed_data';

import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/images.dart';
import 'package:aves/widgets/snoop/snoop_collage_engine.dart';
import 'package:aves/widgets/snoop/snoop_collage_overlay.dart';
import 'package:aves/widgets/snoop/snoop_image_editor.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';

/// Snoop Gallery: magazine style photo collage.
///
/// Layouts come from [snoopLayoutsFor], which composes grids, strips, hero
/// compositions and seeded mosaics, and the exported JPEG is rendered by
/// [renderCollage] with the same numbers the preview uses.
const _aspects = <(String, double)>[
  ('1:1', 1),
  ('4:5', .8),
  ('3:4', .75),
  ('9:16', 9 / 16),
  ('16:9', 16 / 9),
  ('4:3', 4 / 3),
  ('2:3', 2 / 3),
];

const _backgrounds = <(String, int)>[
  ('Preto', 0x000000),
  ('Grafite', 0x16161E),
  ('Branco', 0xFFFFFF),
  ('Bege', 0xEFE6DA),
  ('Areia', 0xD9C7B2),
  ('Roxo', 0x2A1B3D),
  ('Verde', 0x1B2E24),
  ('Rosa', 0xF6D7DD),
];

const _captionSizes = <String>['Pequeno', 'Médio', 'Grande'];
const _captionAligns = <String>['Topo', 'Base esq.', 'Base centro', 'Base dir.'];
const _shapes = <String>['Quadrado', 'Cantos arredondados', 'Círculo'];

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
  final _transforms = <int, List<int>>{};

  late List<SnoopCollageLayout> _layouts;
  late SnoopCollageLayout _layout;
  var _layoutIndex = 0;
  var _mixMode = false;
  var _mixOpacity = 60;
  var _border = 12.0;
  var _aspect = 1.0;
  var _background = 0x000000;
  var _radius = 0.0;
  var _shape = 0;
  var _filter = 0;
  var _text = '';
  var _textSize = 1;
  var _textAlign = 2;
  var _frame = SnoopFrame.none;
  var _stickers = <SnoopSticker>[];
  var _texts = <SnoopTextBlock>[];
  var _transparent = false;
  var _loading = true;
  var _saving = false;

  SnoopCollageOverlay get _overlay => SnoopCollageOverlay(
        frame: _frame,
        stickers: _stickers,
        texts: _texts,
        caption: _text,
        captionSize: _textSize,
        captionAlign: _textAlign,
        margin: _border,
      );

  @override
  void initState() {
    super.initState();
    _entries.addAll(widget.entries);
    final available = widget.available;
    if (available != null) {
      final known = _entries.map((entry) => entry.uri).toSet();
      _available.addAll(available.where((entry) => !known.contains(entry.uri)));
    }
    _syncLayouts();
    _load();
  }

  void _syncLayouts({bool reset = false}) {
    if (_mixMode) {
      _layouts = const [snoopMixLayout];
      _layout = snoopMixLayout;
      _layoutIndex = 0;
      return;
    }
    final count = _entries.length.clamp(2, 10);
    final layouts = snoopLayoutsFor(count);
    _layouts = layouts;
    if (reset) _layoutIndex = 0;
    _layoutIndex = _layoutIndex.clamp(0, layouts.length - 1);
    _layout = layouts[_layoutIndex];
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
    final layout = _layout;
    final sources = <Uint8List>[];
    final transforms = <int>[];
    final slots = layout.cellCount == 1 && _mixMode ? 2 : layout.cellCount;
    for (var i = 0; i < slots; i++) {
      final bytes = i < _entries.length ? _bytes[_entries[i].uri] : null;
      if (bytes == null) break;
      sources.add(bytes);
      transforms.addAll(_transforms[i] ?? const [100, 0, 0]);
    }
    final job = SnoopCollageJob(
      sources: sources,
      cells: layout.cells,
      aspect: _aspect,
      border: (_border * 3).round(),
      background: _background,
      longSide: 2400,
      radius: (_radius * 3).round(),
      shape: _shape,
      transforms: transforms,
      filter: _filter,
      transparent: _transparent,
      mixOpacity: _mixMode ? _mixOpacity : 100,
    );
    var ok = false;
    Object? failure;
    try {
      final pixels = sources.isEmpty ? null : await compute(renderCollage, job);
      if (pixels != null) {
        // Frame, stickers and texts are painted by Skia on top of the photos,
        // so the overlay stays sharp and can be exported as transparent PNG.
        final bytes = await renderSnoopCollageExport(pixels, _overlay, transparent: _transparent);
        if (bytes != null) {
          ok = await saveSnoopImage(
            _entries.first,
            basename: _collageBasename(),
            bytes: bytes,
            mimeType: _transparent ? 'image/png' : null,
          );
        }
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
                Expanded(child: _buildPreview()),
                _buildLayoutStrip(),
                _buildTools(),
              ],
            ),
    );
  }

  Widget _buildPreview() {
    return LayoutBuilder(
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
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_transparent)
                    const CustomPaint(painter: _CheckerPainter())
                  else
                    ColoredBox(color: Color(0xFF000000 | _background)),
                  _filtered(
                    Stack(
                      fit: StackFit.expand,
                      clipBehavior: Clip.hardEdge,
                      children: [
                        for (var i = 0; i < _layout.cellCount; i++) _buildCell(i, size),
                      ],
                    ),
                  ),
                  SnoopCollageOverlayView(
                    overlay: _overlay,
                    onChanged: (overlay) => setState(() {
                      _stickers = overlay.stickers;
                      _texts = overlay.texts;
                    }),
                    onTapTarget: _editOverlayTarget,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCell(int index, Size size) {
    final inset = _border / 2;
    final left = _layout.left(index) * size.width + inset;
    final top = _layout.top(index) * size.height + inset;
    final width = math.max(1.0, _layout.width(index) * size.width - inset * 2);
    final height = math.max(1.0, _layout.height(index) * size.height - inset * 2);
    final bytes = index < _entries.length ? _bytes[_entries[index].uri] : null;
    final transform = _transforms[index] ?? const [100, 0, 0];

    Widget child;
    if (bytes == null) {
      child = GestureDetector(
        onTap: _addPhotos,
        child: const ColoredBox(
          color: Color(0xFF1A1A22),
          child: Center(child: Icon(Icons.add_photo_alternate_outlined, color: Colors.white24, size: 26)),
        ),
      );
    } else {
      Widget image = Image.memory(
        bytes,
        width: width,
        height: height,
        fit: BoxFit.cover,
        cacheWidth: 900,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      );
      if (transform[2] == 1) image = Transform.flip(flipX: true, child: image);
      final turns = transform[1] % 4;
      if (turns != 0) image = Transform.rotate(angle: turns * math.pi / 2, child: image);
      var scale = transform[0] / 100;
      if (turns.isOdd) scale *= math.max(width, height) / math.min(width, height);
      if ((scale - 1).abs() > .001) image = Transform.scale(scale: scale, child: image);
      child = GestureDetector(onTap: () => _editCell(index), child: image);
    }

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: SizedBox(width: width, height: height, child: _clipShape(child)),
    );
  }

  Widget _clipShape(Widget child) {
    switch (_shape) {
      case 1:
        return ClipRRect(borderRadius: BorderRadius.circular(_radius), child: child);
      case 2:
        return ClipOval(child: child);
      default:
        return ClipRect(child: child);
    }
  }

  Future<void> _editOverlayTarget(SnoopOverlayTarget target) async {
    if (target.isText) {
      if (target.index < 0 || target.index >= _texts.length) return;
      final edited = await _textSheet(title: 'Editar frase', initial: _texts[target.index], allowRemove: true);
      if (edited == 'remove') {
        setState(() => _texts = [..._texts]..removeAt(target.index));
        return;
      }
      if (edited is! SnoopTextBlock) return;
      setState(() {
        final texts = List<SnoopTextBlock>.from(_texts);
        texts[target.index] = edited;
        _texts = texts;
      });
    } else {
      if (target.index < 0 || target.index >= _stickers.length) return;
      await _stickerSheet(target.index);
    }
  }

  Future<void> _pickSticker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(child: Text('Figurinhas', style: TextStyle(color: Colors.white, fontSize: 16))),
                    TextButton(onPressed: () => Navigator.of(sheetContext).pop(), child: const Text('Fechar')),
                  ],
                ),
                const Text(
                  'Toque para adicionar, arraste na prévia para posicionar e segure para ajustar o tamanho.',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 190,
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, mainAxisSpacing: 4, crossAxisSpacing: 4),
                    itemCount: snoopStickerGlyphs.length,
                    itemBuilder: (context, index) => InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        setState(() => _stickers = [..._stickers, SnoopSticker(glyph: index)]);
                        setSheetState(() {});
                      },
                      child: Center(child: Text(snoopStickerGlyphs[index], style: const TextStyle(fontSize: 26))),
                    ),
                  ),
                ),
                if (_stickers.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Text('Na colagem', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < _stickers.length; i++)
                        InputChip(
                          label: Text(snoopStickerGlyphs[_stickers[i].glyph], style: const TextStyle(fontSize: 16)),
                          onPressed: () async {
                            await _stickerSheet(i);
                            if (mounted) setSheetState(() {});
                          },
                          onDeleted: () {
                            setState(() => _stickers = [..._stickers]..removeAt(i));
                            setSheetState(() {});
                          },
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _stickerSheet(int index) async {
    var size = _stickers[index].size;
    var rotation = _stickers[index].rotation;
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(snoopStickerGlyphs[_stickers[index].glyph], style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('Ajustar figurinha', style: TextStyle(color: Colors.white, fontSize: 16))),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Tamanho', style: Theme.of(sheetContext).textTheme.labelMedium),
                Slider(
                  value: size,
                  min: .06,
                  max: .45,
                  onChanged: (value) => setSheetState(() => size = value),
                ),
                Text('Rotação', style: Theme.of(sheetContext).textTheme.labelMedium),
                Slider(
                  value: rotation,
                  min: -math.pi,
                  max: math.pi,
                  onChanged: (value) => setSheetState(() => rotation = value),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () => Navigator.of(sheetContext).pop('remove'),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remover'),
                    ),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          final stickers = List<SnoopSticker>.from(_stickers);
                          stickers[index] = stickers[index].copyWith(size: size, rotation: rotation);
                          _stickers = stickers;
                        });
                        Navigator.of(sheetContext).pop();
                      },
                      child: const Text('Concluir'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (action == 'remove' && mounted) {
      setState(() => _stickers = [..._stickers]..removeAt(index));
    }
  }

  Future<void> _addTextBlock() async {
    final block = await _textSheet(title: 'Adicionar frase', initial: const SnoopTextBlock(text: 'Sua frase'));
    if (block is! SnoopTextBlock || block.text.trim().isEmpty || !mounted) return;
    setState(() => _texts = [..._texts, block]);
  }

  /// Returns the edited block, the string 'remove', or null when dismissed.
  Future<Object?> _textSheet({required String title, required SnoopTextBlock initial, bool allowRemove = false}) async {
    final controller = TextEditingController(text: initial.text);
    var size = initial.size;
    var color = initial.color;
    var rotation = initial.rotation;
    final result = await showModalBottomSheet<Object>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(sheetContext).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  style: const TextStyle(color: Colors.white),
                  maxLength: 80,
                  decoration: const InputDecoration(hintText: 'Escreva algo'),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final option in _textColors)
                      GestureDetector(
                        onTap: () => setSheetState(() => color = option.$2),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Color(option.$2),
                            shape: BoxShape.circle,
                            border: Border.all(color: color == option.$2 ? const Color(0xFF8B5CF6) : Colors.white24, width: color == option.$2 ? 3 : 1),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text('Tamanho', style: Theme.of(sheetContext).textTheme.labelMedium),
                Slider(
                  value: size,
                  min: .03,
                  max: .20,
                  onChanged: (value) => setSheetState(() => size = value),
                ),
                Text('Rotação', style: Theme.of(sheetContext).textTheme.labelMedium),
                Slider(
                  value: rotation,
                  min: -math.pi / 6,
                  max: math.pi / 6,
                  onChanged: (value) => setSheetState(() => rotation = value),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (allowRemove)
                      TextButton.icon(
                        onPressed: () => Navigator.of(sheetContext).pop('remove'),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remover'),
                      )
                    else
                      const SizedBox.shrink(),
                    FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(
                        initial.copyWith(
                          text: controller.text.trim(),
                          size: size,
                          color: color,
                          rotation: rotation,
                        ),
                      ),
                      child: Text(allowRemove ? 'Aplicar' : 'Adicionar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return result;
  }

  Widget _buildLayoutStrip() {
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _layouts.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          if (index == _layouts.length) {
            return GestureDetector(
              onTap: _pickLayout,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white24),
                ),
                child: const Center(child: Icon(Icons.grid_view, color: Colors.white70, size: 24)),
              ),
            );
          }
          final selected = _layouts[index] == _layout;
          return GestureDetector(
            onTap: () => setState(() {
              _layoutIndex = index;
              _layout = _layouts[index];
              _mixMode = false;
            }),
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: selected ? const Color(0xFF8B5CF6) : Colors.white24, width: selected ? 2 : 1),
              ),
              padding: const EdgeInsets.all(6),
              child: CustomPaint(painter: _LayoutPainter(_layouts[index], selected)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTools() {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 74,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
          children: [
            _tool(Icons.dashboard_customize_outlined, 'Modelo', _pickTemplate),
            _tool(Icons.grid_view, 'Layout', _pickLayout),
            _tool(Icons.filter_frames, 'Moldura', _pickFrame),
            _tool(Icons.emoji_emotions_outlined, 'Figurinha', _pickSticker),
            _tool(Icons.title, 'Frase', _addTextBlock),
            _tool(Icons.border_style, 'Borda', _pickBorder),
            _tool(Icons.aspect_ratio, 'Proporção', _pickAspect),
            _tool(Icons.format_color_fill, 'Fundo', _pickBackground),
            _tool(Icons.rounded_corner, 'Forma', _pickShape),
            _tool(Icons.auto_awesome, 'Filtro', _pickFilter),
            _tool(Icons.text_fields, 'Legenda', _pickText),
            _tool(Icons.blur_on, 'Misturar', _pickMix),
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Future<List<AvesEntry>> _pickPhotos({bool single = false}) async {
    final candidates = [for (final entry in _available) if (!_entries.contains(entry)) entry];
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nenhuma outra foto para adicionar')));
      return const [];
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
                      Expanded(
                        child: Text(
                          single ? 'Trocar foto' : 'Adicionar fotos',
                          style: const TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                      TextButton(
                        onPressed: picked.isEmpty ? null : () => Navigator.of(sheetContext).pop(),
                        child: Text(picked.isEmpty ? (single ? 'Usar' : 'Adicionar') : 'Adicionar (${picked.length})'),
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
                          if (single) {
                            picked
                              ..clear()
                              ..add(entry);
                            Navigator.of(sheetContext).pop();
                            return;
                          }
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
    return picked;
  }

  Future<void> _addPhotos() async {
    final picked = await _pickPhotos();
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
      _transforms.clear();
      _syncLayouts(reset: !_mixMode);
    });
  }

  Future<void> _replacePhoto(int index) async {
    final picked = await _pickPhotos(single: true);
    if (picked.isEmpty || !mounted) return;
    final entry = picked.first;
    final bytes = await readSnoopEntryBytes(entry);
    if (!mounted || bytes == null) return;
    setState(() {
      _entries[index] = entry;
      _bytes[entry.uri] = bytes;
      _transforms.remove(index);
      _syncLayouts();
    });
  }

  Future<void> _pickLayout() async {
    var count = math.max(2, _entries.length.clamp(2, 10));
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final options = snoopLayoutsFor(count);
          return SafeArea(
            top: false,
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * .62,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
                    child: Row(children: [Expanded(child: Text('Layout', style: TextStyle(color: Colors.white, fontSize: 16)))]),
                  ),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: 9,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final photos = index + 2;
                        return ChoiceChip(
                          label: Text('$photos fotos'),
                          selected: photos == count,
                          onSelected: (_) => setSheetState(() => count = photos),
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: .86,
                      ),
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final option = options[index];
                        final selected = option == _layout;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _layouts = options;
                              _layout = option;
                              _layoutIndex = index;
                              _mixMode = false;
                            });
                            Navigator.of(sheetContext).pop();
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: selected ? const Color(0xFF8B5CF6) : Colors.white24, width: selected ? 2 : 1),
                            ),
                            padding: const EdgeInsets.all(8),
                            child: CustomPaint(painter: _LayoutPainter(option, selected)),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickBorder() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Espaçamento: ${_border.round()}', style: const TextStyle(color: Colors.white)),
              Slider(
                value: _border,
                min: 0,
                max: 40,
                divisions: 40,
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
      builder: (sheetContext) => SafeArea(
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
                    Navigator.of(sheetContext).pop();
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
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (label, color) in _backgrounds)
                    ChoiceChip(
                      label: Text(label),
                      selected: !_transparent && _background == color,
                      onSelected: (_) {
                        setState(() {
                          _background = color;
                          _transparent = false;
                        });
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                  ChoiceChip(
                    avatar: const Icon(Icons.grid_on, size: 16),
                    label: const Text('Transparente'),
                    selected: _transparent,
                    onSelected: (_) {
                      setState(() => _transparent = !_transparent);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'O fundo transparente é salvo em PNG, ótimo para usar a colagem em cima de outras imagens.',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickFrame() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text('Moldura', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < snoopFrameNames.length; i++)
                  ListTile(
                    onTap: () {
                      setState(() => _frame = SnoopFrame.values[i]);
                      Navigator.of(sheetContext).pop();
                    },
                    leading: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white12),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: CustomPaint(painter: _FrameThumbPainter(SnoopFrame.values[i])),
                    ),
                    title: Text(snoopFrameNames[i], style: const TextStyle(color: Colors.white)),
                    subtitle: Text(snoopFrameHints[i], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    trailing: _frame == SnoopFrame.values[i] ? const Icon(Icons.check_circle, color: Color(0xFF8B5CF6)) : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickTemplate() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('Modelos', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(6, 2, 6, 8),
                child: Text('Um toque ajusta fundo, moldura, filtro e proporção.', style: TextStyle(color: Colors.white54, fontSize: 12)),
              ),
              for (final template in _templates)
                ListTile(
                  onTap: () {
                    setState(() => _applyTemplate(template));
                    Navigator.of(sheetContext).pop();
                  },
                  leading: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Color(0xFF000000 | template.background),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.white24),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: CustomPaint(painter: _FrameThumbPainter(template.frame)),
                  ),
                  title: Text(template.name, style: const TextStyle(color: Colors.white)),
                  subtitle: Text(template.hint, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _applyTemplate(_Template template) {
    _aspect = template.aspect;
    _border = template.border;
    _background = template.background;
    _frame = template.frame;
    _filter = template.filter;
    _transparent = false;
    _syncLayouts();
  }

  Future<void> _pickShape() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var shape = 0; shape < _shapes.length; shape++)
                      ChoiceChip(
                        label: Text(_shapes[shape]),
                        selected: _shape == shape,
                        onSelected: (_) {
                          setSheetState(() {});
                          setState(() {
                            _shape = shape;
                            if (shape == 1 && _radius < 4) _radius = 16;
                          });
                        },
                      ),
                  ],
                ),
                if (_shape == 1) ...[
                  const SizedBox(height: 12),
                  Text('Arredondamento: ${_radius.round()}', style: const TextStyle(color: Colors.white)),
                  Slider(
                    value: _radius,
                    min: 0,
                    max: 48,
                    divisions: 48,
                    onChanged: (v) {
                      setSheetState(() {});
                      setState(() => _radius = v);
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickFilter() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var index = 0; index < snoopCollageFilters.length; index++)
                ChoiceChip(
                  label: Text(snoopCollageFilters[index]),
                  selected: _filter == index,
                  onSelected: (_) {
                    setState(() => _filter = index);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickText() async {
    final controller = TextEditingController(text: _text);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.of(sheetContext).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Texto na colagem', style: TextStyle(color: Colors.white, fontSize: 16)),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 40,
                style: const TextStyle(color: Colors.white),
                onChanged: (value) => setSheetState(() {}),
                decoration: const InputDecoration(hintText: 'Escreva uma legenda'),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  for (var size = 0; size < _captionSizes.length; size++)
                    ChoiceChip(
                      label: Text(_captionSizes[size]),
                      selected: _textSize == size,
                      onSelected: (_) {
                        setSheetState(() {});
                        setState(() => _textSize = size);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var align = 0; align < _captionAligns.length; align++)
                    ChoiceChip(
                      label: Text(_captionAligns[align]),
                      selected: _textAlign == align,
                      onSelected: (_) {
                        setSheetState(() {});
                        setState(() => _textAlign = align);
                      },
                    ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () {
                      _text = '';
                      Navigator.of(sheetContext).pop();
                      setState(() {});
                    },
                    child: const Text('Limpar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      setState(() => _text = controller.text.trim());
                      Navigator.of(sheetContext).pop();
                    },
                    child: const Text('Aplicar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickMix() async {
    if (_entries.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Adicione pelo menos duas fotos para misturar')));
      return;
    }
    setState(() {
      _mixMode = true;
      _syncLayouts();
    });
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Misturar fotos', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 4),
                Text('A segunda foto aparece sobre a primeira com opacidade.', style: TextStyle(color: Colors.white.withValues(alpha: .6), fontSize: 12)),
                const SizedBox(height: 12),
                Text('Opacidade: $_mixOpacity%', style: const TextStyle(color: Colors.white)),
                Slider(
                  value: _mixOpacity.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  onChanged: (v) {
                    setSheetState(() {});
                    setState(() => _mixOpacity = v.round());
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _mixMode = false;
                          _syncLayouts();
                        });
                        Navigator.of(sheetContext).pop();
                      },
                      child: const Text('Sair da mistura'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(onPressed: () => Navigator.of(sheetContext).pop(), child: const Text('Pronto')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editCell(int index) async {
    final transform = List<int>.from(_transforms[index] ?? const [100, 0, 0]);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF14141B),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Foto ${index + 1}', style: const TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        setSheetState(() => transform[1] = (transform[1] + 3) % 4);
                        setState(() => _transforms[index] = List<int>.from(transform));
                      },
                      icon: const Icon(Icons.rotate_left),
                      label: const Text('Girar'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setSheetState(() => transform[1] = (transform[1] + 1) % 4);
                        setState(() => _transforms[index] = List<int>.from(transform));
                      },
                      icon: const Icon(Icons.rotate_right),
                      label: const Text('Girar'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setSheetState(() => transform[2] = transform[2] == 1 ? 0 : 1);
                        setState(() => _transforms[index] = List<int>.from(transform));
                      },
                      icon: Icon(Icons.flip, color: transform[2] == 1 ? const Color(0xFF8B5CF6) : null),
                      label: const Text('Espelhar'),
                    ),
                  ],
                ),
                Text('Zoom: ${(transform[0] / 100).toStringAsFixed(1)}x', style: const TextStyle(color: Colors.white)),
                Slider(
                  value: transform[0] / 100,
                  min: 1,
                  max: 2.5,
                  divisions: 15,
                  onChanged: (v) {
                    setSheetState(() => transform[0] = (v * 100).round());
                    setState(() => _transforms[index] = List<int>.from(transform));
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _replacePhoto(index);
                      },
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Trocar foto'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _entries.removeAt(index);
                          _transforms.clear();
                          _syncLayouts(reset: !_mixMode);
                        });
                        Navigator.of(sheetContext).pop();
                        if (_entries.isEmpty && mounted) Navigator.of(context).pop(false);
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remover'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<ColorFilter> _filterSteps(int filter) {
    switch (filter) {
      case 1:
        return [_grayscale()];
      case 2:
        return [_sepia()];
      case 3:
        return [_saturation(1.4)];
      case 4:
        return [_saturation(.75), _brightness(1.06)];
      case 5:
        return [_contrast(1.35)];
      case 6:
        return [_sepia(), _contrast(.92), _brightness(1.03)];
      case 7:
        return [_hue(12), _saturation(1.12)];
      case 8:
        return [_hue(-12), _saturation(1.05)];
      default:
        return const [];
    }
  }

  Widget _filtered(Widget child) {
    for (final step in _filterSteps(_filter)) {
      child = ColorFiltered(colorFilter: step, child: child);
    }
    return child;
  }

  ColorFilter _grayscale() => const ColorFilter.matrix([
        .2126, .7152, .0722, 0, 0,
        .2126, .7152, .0722, 0, 0,
        .2126, .7152, .0722, 0, 0,
        0, 0, 0, 1, 0,
      ]);

  ColorFilter _sepia() => const ColorFilter.matrix([
        .393, .769, .189, 0, 0,
        .349, .686, .168, 0, 0,
        .272, .534, .131, 0, 0,
        0, 0, 0, 1, 0,
      ]);

  ColorFilter _saturation(double s) {
    const lr = .2126, lg = .7152, lb = .0722;
    final sr = (1 - s) * lr, sg = (1 - s) * lg, sb = (1 - s) * lb;
    return ColorFilter.matrix([
      sr + s, sg, sb, 0, 0,
      sr, sg + s, sb, 0, 0,
      sr, sg, sb + s, 0, 0,
      0, 0, 0, 1, 0,
    ]);
  }

  ColorFilter _contrast(double c) {
    final t = 128 * (1 - c);
    return ColorFilter.matrix([
      c, 0, 0, 0, t,
      0, c, 0, 0, t,
      0, 0, c, 0, t,
      0, 0, 0, 1, 0,
    ]);
  }

  ColorFilter _brightness(double b) => ColorFilter.matrix([
        b, 0, 0, 0, 0,
        0, b, 0, 0, 0,
        0, 0, b, 0, 0,
        0, 0, 0, 1, 0,
      ]);

  ColorFilter _hue(double degrees) {
    final angle = degrees * math.pi / 180;
    final c = math.cos(angle), s = math.sin(angle);
    const lr = .213, lg = .715, lb = .072;
    final a00 = lr + c * (1 - lr) + s * -lr;
    final a01 = lg + c * -lg + s * -lg;
    final a02 = lb + c * -lb + s * (1 - lb);
    final a10 = lr + c * -lr + s * .143;
    final a11 = lg + c * (1 - lg) + s * .140;
    final a12 = lb + c * -lb + s * -.283;
    final a20 = lr + c * -lr + s * -.787;
    final a21 = lg + c * -lg + s * .715;
    final a22 = lb + c * (1 - lb) + s * .072;
    return ColorFilter.matrix([
      a00, a01, a02, 0, 0,
      a10, a11, a12, 0, 0,
      a20, a21, a22, 0, 0,
      0, 0, 0, 1, 0,
    ]);
  }
}

class _LayoutPainter extends CustomPainter {
  const _LayoutPainter(this.layout, this.selected);

  final SnoopCollageLayout layout;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = selected ? const Color(0xFF8B5CF6) : Colors.white70;
    for (var i = 0; i < layout.cellCount; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          layout.left(i) * size.width,
          layout.top(i) * size.height,
          layout.width(i) * size.width - 1.2,
          layout.height(i) * size.height - 1.2,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_LayoutPainter oldDelegate) =>
      oldDelegate.selected != selected || oldDelegate.layout != layout;
}

const _textColors = <(String, int)>[
  ('Branco', 0xFFFFFFFF),
  ('Preto', 0xFF111111),
  ('Roxo', 0xFF8B5CF6),
  ('Rosa', 0xFFF472B6),
  ('Amarelo', 0xFFFDE047),
  ('Vermelho', 0xFFEF4444),
  ('Ciano', 0xFF22D3EE),
];

class _Template {
  const _Template(this.name, this.hint, this.aspect, this.border, this.background, this.frame, this.filter);

  final String name;
  final String hint;
  final double aspect;
  final double border;
  final int background;
  final SnoopFrame frame;
  final int filter;
}

const _templates = <_Template>[
  _Template('Polaroid', 'Clássico instantâneo, com faixa branca embaixo.', 1, 18, 0xFFFFFF, SnoopFrame.polaroid, 3),
  _Template('Retrô', 'Cores lavadas, cantos dobrados e papel bege.', .8, 22, 0xEFE6DA, SnoopFrame.folded, 6),
  _Template('Neon', 'Fundo roxo, cores fortes e composição justa.', 1, 8, 0x2A1B3D, SnoopFrame.none, 3),
  _Template('Viagem', 'Areia quente, fita adesiva e formato vertical.', 9 / 16, 16, 0xD9C7B2, SnoopFrame.tape, 7),
  _Template('Aniversário', 'Rosa, fita e clima de festa.', 4 / 5, 14, 0xF6D7DD, SnoopFrame.tape, 3),
  _Template('Minimalista', 'Preto, borda larga e sem filtro.', 1, 34, 0x000000, SnoopFrame.none, 0),
];

/// Checkerboard shown behind the collage when the background is transparent.
class _CheckerPainter extends CustomPainter {
  const _CheckerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const unit = 14.0;
    final light = Paint()..color = const Color(0xFF2C2C34);
    final dark = Paint()..color = const Color(0xFF1B1B21);
    canvas.drawRect(Offset.zero & size, dark);
    for (var y = 0; y * unit < size.height; y++) {
      for (var x = 0; x * unit < size.width; x++) {
        if ((x + y).isEven) continue;
        canvas.drawRect(Rect.fromLTWH(x * unit, y * unit, unit, unit), light);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerPainter oldDelegate) => false;
}

class _FrameThumbPainter extends CustomPainter {
  const _FrameThumbPainter(this.frame);

  final SnoopFrame frame;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF3A3A44));
    paintSnoopOverlay(canvas, size, SnoopCollageOverlay(frame: frame));
  }

  @override
  bool shouldRepaint(covariant _FrameThumbPainter oldDelegate) => oldDelegate.frame != frame;
}

/// Human readable file name for an exported collage,
/// e.g. `Snoop_Colagem_2026-11-27_173245`.
String _collageBasename([DateTime? now]) {
  final stamp = now ?? DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final date = '${stamp.year}-${two(stamp.month)}-${two(stamp.day)}';
  final time = '${two(stamp.hour)}${two(stamp.minute)}${two(stamp.second)}';
  return 'Snoop_Colagem_${date}_$time';
}