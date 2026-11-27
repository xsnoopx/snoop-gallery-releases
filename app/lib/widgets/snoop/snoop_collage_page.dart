import 'dart:math' as math;
import 'dart:typed_data';

import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/images.dart';
import 'package:aves/widgets/snoop/snoop_collage_engine.dart';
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
      text: _text,
      textSize: _textSize,
      textAlign: _textAlign,
      mixOpacity: _mixMode ? _mixOpacity : 100,
    );
    var ok = false;
    Object? failure;
    try {
      final result = sources.isEmpty ? null : await compute(renderCollage, job);
      if (result != null) {
        ok = await saveSnoopImage(
          _entries.first,
          basename: 'snoop_colagem_${DateTime.now().millisecondsSinceEpoch}',
          bytes: result,
        );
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
            child: ColoredBox(
              color: Color(0xFF000000 | _background),
              child: _filtered(
                Stack(
                  fit: StackFit.expand,
                  clipBehavior: Clip.hardEdge,
                  children: [
                    for (var i = 0; i < _layout.cellCount; i++) _buildCell(i, size),
                    if (_text.trim().isNotEmpty) _buildCaption(),
                  ],
                ),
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

  Widget _buildCaption() {
    final alignment = switch (_textAlign) {
      0 => Alignment.topLeft,
      1 => Alignment.bottomLeft,
      2 => Alignment.bottomCenter,
      _ => Alignment.bottomRight,
    };
    final fontSize = switch (_textSize) {
      0 => 12.0,
      1 => 18.0,
      _ => 28.0,
    };
    return Align(
      alignment: alignment,
      child: Padding(
        padding: EdgeInsets.all(math.max(6, _border)),
        child: Text(
          _text,
          style: TextStyle(
            color: Colors.white,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
            shadows: const [Shadow(blurRadius: 4, color: Colors.black54)],
          ),
        ),
      ),
    );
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
            _tool(Icons.grid_view, 'Layout', _pickLayout),
            _tool(Icons.border_style, 'Borda', _pickBorder),
            _tool(Icons.aspect_ratio, 'Proporção', _pickAspect),
            _tool(Icons.format_color_fill, 'Fundo', _pickBackground),
            _tool(Icons.rounded_corner, 'Forma', _pickShape),
            _tool(Icons.auto_awesome, 'Filtro', _pickFilter),
            _tool(Icons.text_fields, 'Texto', _pickText),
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
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (label, color) in _backgrounds)
                ChoiceChip(
                  label: Text(label),
                  selected: _background == color,
                  onSelected: (_) {
                    setState(() => _background = color);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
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
