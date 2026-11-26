import 'package:aves/services/snoop_update_service.dart';
import 'package:aves/widgets/dialogs/aves_dialog.dart';
import 'package:material_ui/material_ui.dart';

const _gold = Color(0xFFFFC42E);
const _dim = Color(0xFFA29BB5);

/// Verifica e, se houver, oferece a atualização. Silenciosa quando já está na última versão.
Future<void> checkSnoopUpdate(BuildContext context, {bool manual = false}) async {
  final update = await snoopUpdateService.check();
  if (!context.mounted) return;
  if (update == null) {
    if (manual) {
      await showDialog<void>(
        context: context,
        builder: (_) => const AvesMessageDialog(
          message: 'Você já está na versão mais recente.',
          actions: const [OkButton()],
        ),
      );
    }
    return;
  }
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => SnoopUpdateDialog(update: update),
  );
}

class SnoopUpdateDialog extends StatefulWidget {
  final SnoopUpdate update;

  const new({super.key, required this.update});

  @override
  State<SnoopUpdateDialog> createState() => _SnoopUpdateDialogState();
}

class _SnoopUpdateDialogState extends State<SnoopUpdateDialog> {
  String? _apkPath;
  double? _progress;
  String? _status;
  bool _failed = false;

  Future<void> _download() async {
    setState(() {
      _progress = 0;
      _status = 'Baixando…';
      _failed = false;
    });
    final path = await snoopUpdateService.download(
      widget.update,
      onProgress: (v) {
        if (!mounted) return;
        setState(() => _progress = v.clamp(0, 1));
      },
    );
    if (!mounted) return;
    if (path == null) {
      setState(() {
        _failed = true;
        _status = 'Não foi possível baixar o APK. Verifique a conexão e tente de novo.';
      });
      return;
    }
    setState(() {
      _apkPath = path;
      _progress = null;
      _status = 'Pronto para instalar.';
    });
    await _install();
  }

  Future<void> _install() async {
    final path = _apkPath;
    if (path == null) return;
    final result = await snoopUpdateService.install(path);
    if (!mounted) return;
    switch (result) {
      case 'ok':
        Navigator.of(context).maybePop();
        break;
      case 'permission_required':
        setState(() {
          _failed = true;
          _status = 'Permita instalar apps desconhecidos para o Snoop Gallery e toque em Instalar de novo.';
        });
        break;
      default:
        setState(() {
          _failed = true;
          _status = 'Não foi possível abrir o instalador. O APK está em: $path';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final update = widget.update;
    final size = update.size;
    final busy = _progress != null;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Versão ${update.version} disponível', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text(
          size != null ? 'Tamanho: ${_formatSize(size)}' : 'APK assinado pelo projeto',
          style: const TextStyle(color: _dim, fontSize: 13),
        ),
        if (_status != null) ...[
          const SizedBox(height: 14),
          Text(_status!, style: TextStyle(color: _failed ? const Color(0xFFFF6B6B) : _dim, fontSize: 13)),
        ],
        if (busy) ...[
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(6)),
            child: LinearProgressIndicator(
              value: _progress == 0 ? null : _progress,
              minHeight: 6,
              color: _gold,
            ),
          ),
          const SizedBox(height: 6),
          Text('${((_progress ?? 0) * 100).round()}%', style: const TextStyle(color: _dim, fontSize: 12)),
        ],
      ],
    );

    return AvesDialog(
      title: 'Atualização do Snoop Gallery',
      content: content,
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).maybePop(),
          child: Text(busy ? 'Baixando' : 'Depois'),
        ),
        FilledButton(
          onPressed: busy ? null : (_apkPath != null && !_failed ? _install : _download),
          child: Text(_apkPath != null && !_failed ? 'Instalar' : 'Atualizar agora'),
        ),
      ],
    );
  }

  static String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '$bytes B';
  }
}
