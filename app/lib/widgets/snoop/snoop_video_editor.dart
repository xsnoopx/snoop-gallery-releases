import 'dart:async';

import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/images.dart';
import 'package:aves/services/common/channel.dart';
import 'package:material_ui/material_ui.dart';

/// Snoop Gallery: corte e velocidade de video.
///
/// O reprocessamento roda no Android pelo Transformer do Media3 e o arquivo
/// final entra na galeria em Movies/Snoop Gallery.
const _speeds = <double>[.5, 1, 1.5, 2, 3];

class SnoopVideoEditorPage extends StatefulWidget {
  const SnoopVideoEditorPage({super.key, required this.entry});

  final AvesEntry entry;

  static const routeName = 'snoop-video-edit';

  @override
  State<SnoopVideoEditorPage> createState() => _SnoopVideoEditorPageState();
}

class _SnoopVideoEditorPageState extends State<SnoopVideoEditorPage> {
  static const _channel = AvesMethodChannel('snoop/video_edit');

  double _start = 0;
  double _end = 0;
  double _speed = 1;
  bool _mute = false;
  bool _saving = false;

  int get _durationMs => widget.entry.durationMillis ?? 0;

  @override
  void initState() {
    super.initState();
    _end = _durationMs.toDouble();
  }

  String _fmt(double ms) {
    final total = (ms / 1000).round();
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_durationMs <= 0) {
      _toast('Duração do vídeo desconhecida');
      return;
    }
    final start = _start.round();
    final end = _end.round();
    if (end - start < 500) {
      _toast('Selecione pelo menos meio segundo');
      return;
    }
    setState(() => _saving = true);
    try {
      final name = 'snoop_video_${DateTime.now().millisecondsSinceEpoch}';
      final uri = await _channel.invokeMethod<String>('edit', {
        'uri': widget.entry.uri,
        'startMs': start,
        'endMs': end,
        'speed': _speed,
        'mute': _mute,
        'name': name,
      });
      if (!mounted) return;
      if (uri == null) {
        setState(() => _saving = false);
        _toast('Não foi possível salvar o vídeo');
        return;
      }
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast('Falha ao editar: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = _durationMs.toDouble();
    final ready = duration > 0;
    final start = _start.clamp(0.0, duration);
    final end = _end.clamp(start + 1, duration);
    final outSeconds = ((end - start) / 1000 / _speed);
    final outDuration = Duration(milliseconds: (outSeconds * 1000).round());
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar vídeo'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: const Text('Salvar'),
          ),
        ],
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Container(
                    color: Colors.black,
                    child: Image(
                      image: widget.entry.getThumbnail(extent: 1024),
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('Corte', style: theme.textTheme.titleMedium),
              if (!ready)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('Não foi possível ler a duração deste vídeo.', style: theme.textTheme.bodyMedium),
                )
              else ...[
                RangeSlider(
                  values: RangeValues(start, end),
                  min: 0,
                  max: duration,
                  labels: RangeLabels(_fmt(start), _fmt(end)),
                  onChanged: (values) => setState(() {
                    _start = values.start;
                    _end = values.end;
                  }),
                ),
                Row(
                  children: [
                    _chip(theme, 'Início', _fmt(start)),
                    const SizedBox(width: 8),
                    _chip(theme, 'Fim', _fmt(end)),
                    const SizedBox(width: 8),
                    _chip(theme, 'Resultado', _fmt(outDuration.inMilliseconds.toDouble())),
                  ],
                ),
              ],
              const SizedBox(height: 22),
              Text('Velocidade', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final speed in _speeds)
                    ChoiceChip(
                      label: Text('${speed}x'),
                      selected: _speed == speed,
                      onSelected: (_) => setState(() => _speed = speed),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Remover áudio'),
                value: _mute,
                onChanged: (value) => setState(() => _mute = value),
              ),
              const SizedBox(height: 8),
              Text(
                _speed == 1
                    ? 'O corte mantém a qualidade original e o vídeo é salvo em Movies/Snoop Gallery.'
                    : 'Com velocidade diferente de 1x o vídeo é recodificado em H.264 e salvo em Movies/Snoop Gallery.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.movie_creation_outlined),
                label: const Text('Cortar e salvar'),
              ),
            ],
          ),
          if (_saving)
            const Positioned.fill(
              child: ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Processando o vídeo...', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(ThemeData theme, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .6),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.labelSmall),
            const SizedBox(height: 2),
            Text(value, style: theme.textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}
