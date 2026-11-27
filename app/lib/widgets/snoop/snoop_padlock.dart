import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/services/snoop_lock_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _gold = Color(0xFFFFC42E);
const _surface = Color(0xFF151020);
const _line = Color(0xFF2A2138);
const _tx = Color(0xFFF4F0FF);
const _dim = Color(0xFFA29BB5);
const _danger = Color(0xFFFF6B6B);

/// Padlock shown in the collection app bar, toggling the "Modo Privativo".
class SnoopPadlockButton extends StatefulWidget {
  const SnoopPadlockButton({super.key});

  @override
  State<SnoopPadlockButton> createState() => _SnoopPadlockButtonState();
}

class _SnoopPadlockButtonState extends State<SnoopPadlockButton> {
  @override
  void initState() {
    super.initState();
    snoopLock.load();
  }

  Future<void> _toggle() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (snoopLock.isActive) {
      final unlocked = await showSnoopUnlockSheet(context);
      if (unlocked) {
        messenger?.showSnackBar(const SnackBar(content: Text('Modo Privativo desativado')));
      }
      return;
    }
    if (!_contentInScope()) {
      messenger?.showSnackBar(const SnackBar(content: Text('O cadeado só atua nas pastas/álbuns escolhidos em Ajustes › Modo Privativo')));
      return;
    }
    if (!await snoopLock.canProtect()) {
      messenger?.showSnackBar(const SnackBar(content: Text('Defina a senha do cadeado em Ajustes › Modo Privativo antes de usar o bloqueio')));
      return;
    }
    final ok = await snoopLock.activate();
    if (!ok) {
      messenger?.showSnackBar(const SnackBar(content: Text('Não foi possível ativar o Modo Privativo')));
      return;
    }
    if (!mounted) return;
    // Snoop Gallery: the protection is enforced in app (no system screen pinning dialog/hint).
    // The gallery stays fully usable: captures are blocked and the app asks for the PIN again
    // whenever it comes back from the background. The action locks right away on demand.
    messenger?.showSnackBar(
      SnackBar(
        content: const Text('Modo Privativo ativo · capturas bloqueadas'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(label: 'Travar agora', onPressed: _lockNow),
      ),
    );
  }

  void _lockNow() {
    if (!snoopLock.isActive) return;
    Navigator.of(context, rootNavigator: true).push(SnoopLockPage.route());
  }

  /// The padlock is only actionable when the visible content belongs to the
  /// scope configured in Settings (general / selected folders / selected albums).
  bool _contentInScope() {
    final scope = snoopLock.scope;
    if (scope == SnoopLockScope.general) return true;
    final allowed = scope == SnoopLockScope.folders ? snoopLock.folders : snoopLock.albums;
    if (allowed.isEmpty) return false;
    try {
      final lens = Provider.of<CollectionLens>(context, listen: false);
      final entries = lens.sortedEntries;
      if (entries.isEmpty) return false;
      return entries.every((entry) => allowed.contains(entry.directory));
    } catch (_) {
      // outside a collection page (e.g. viewer): keep the padlock usable
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: snoopLock,
      builder: (context, _) {
        final active = snoopLock.isActive;
        return IconButton(
          tooltip: active ? 'Modo Privativo ativo' : 'Modo Privativo',
          onPressed: _toggle,
          icon: Icon(
            active ? Icons.lock : Icons.lock_open_outlined,
            color: active ? _gold : null,
          ),
        );
      },
    );
  }
}

/// Asks for the PIN (or the device credential).
///
/// With [leaveMode] the protection is turned off on success; without it the app
/// is only unlocked for this session and the protection stays on.
Future<bool> showSnoopUnlockSheet(BuildContext context, {bool leaveMode = true}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => SnoopUnlockSheet(leaveMode: leaveMode),
  );
  return result ?? false;
}

class SnoopUnlockSheet extends StatefulWidget {
  const SnoopUnlockSheet({super.key, this.leaveMode = true});

  final bool leaveMode;

  @override
  State<SnoopUnlockSheet> createState() => _SnoopUnlockSheetState();
}

class _SnoopUnlockSheetState extends State<SnoopUnlockSheet> {
  static const _pinLength = 4;

  String _pin = '';
  bool _busy = false;
  String? _error;

  void _append(String digit) {
    if (_busy || _pin.length >= _pinLength) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == _pinLength) _submit();
  }

  void _backspace() {
    if (_busy || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = widget.leaveMode ? await snoopLock.tryUnlock(_pin) : await snoopLock.unlockSession(_pin);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _pin = '';
      _error = 'Senha incorreta. Restam ' + snoopLock.remainingAttempts.toString() + ' tentativa(s).';
    });
  }

  Future<void> _useDeviceCredential() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = widget.leaveMode ? await snoopLock.unlockWithDeviceCredential() : await snoopLock.unlockSessionWithDeviceCredential();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = 'Não foi possível confirmar a senha do celular.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasPin = snoopLock.hasCustomPin;
    final canFallback = snoopLock.canUseDeviceCredential;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.all(10),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        decoration: BoxDecoration(
          color: _surface.withValues(alpha: 0.98),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: _line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(color: _line, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 18),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock, color: _gold, size: 28),
            ),
            const SizedBox(height: 12),
            const Text(
              'Modo Privativo',
              style: TextStyle(color: _tx, fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              hasPin ? 'Digite a senha do cadeado' : 'Confirme a senha do celular para destravar',
              style: const TextStyle(color: _dim, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            if (hasPin) ...[
              _buildDots(),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(color: _danger, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 14),
              _buildKeypad(),
            ],
            if (!hasPin || canFallback) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _useDeviceCredential,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Usar senha do celular'),
              ),
            ],
            if (!hasPin && _error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: _danger, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Continuar bloqueado', style: TextStyle(color: _dim)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pinLength, (index) {
        final filled = index < _pin.length;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 7),
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? _gold : Colors.transparent,
            border: Border.all(color: filled ? _gold : _line, width: 1.5),
          ),
        );
      }),
    );
  }

  Widget _buildKeypad() {
    Widget key(String digit) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: AspectRatio(
            aspectRatio: 1.6,
            child: TextButton(
              onPressed: _busy ? null : () => _append(digit),
              style: TextButton.styleFrom(
                foregroundColor: _tx,
                backgroundColor: Colors.white.withValues(alpha: 0.04),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(digit, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      );
    }

    Widget row(List<String> digits) => Row(children: digits.map(key).toList());

    return Column(
      children: [
        row(['1', '2', '3']),
        row(['4', '5', '6']),
        row(['7', '8', '9']),
        Row(
          children: [
            const Spacer(),
            key('0'),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: AspectRatio(
                  aspectRatio: 1.6,
                  child: IconButton(
                    onPressed: _busy ? null : _backspace,
                    icon: const Icon(Icons.backspace_outlined, color: _dim),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Full screen shown while the "Modo Privativo" is active.
///
/// It replaces the platform screen pinning (which made Android display its own
/// "pin app" dialog and the "swipe up to unpin" hint). Here the only way out is
/// tapping the padlock and confirming the PIN (or the device credential).
class SnoopLockPage extends StatefulWidget {
  const SnoopLockPage({super.key});

  static Route<void> route() => PageRouteBuilder<void>(
    opaque: true,
    barrierColor: _surface,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, _, _) => const SnoopLockPage(),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
  );

  @override
  State<SnoopLockPage> createState() => _SnoopLockPageState();
}

class _SnoopLockPageState extends State<SnoopLockPage> {
  @override
  void initState() {
    super.initState();
    // the lock screen owns the whole screen: hide any snack bar left behind
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    });
  }

  Future<void> _unlock() async {
    // keeps the protection on: only this session is unlocked
    final unlocked = await showSnoopUnlockSheet(context, leaveMode: false);
    if (unlocked && mounted) {
      // imperative pop on purpose: `maybePop` would be blocked by the `PopScope` below
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _surface,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: _unlock,
                  child: Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _gold.withValues(alpha: 0.12),
                      border: Border.all(color: _gold.withValues(alpha: 0.45)),
                    ),
                    child: const Icon(Icons.lock, color: _gold, size: 52),
                  ),
                ),
                const SizedBox(height: 26),
                const Text(
                  'Modo Privativo',
                  style: TextStyle(color: _tx, fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Toque no cadeado para desbloquear',
                  style: TextStyle(color: _dim, fontSize: 15),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: _unlock,
                  icon: const Icon(Icons.lock_open_outlined),
                  label: const Text('Desbloquear'),
                  style: FilledButton.styleFrom(backgroundColor: _gold, foregroundColor: Colors.black),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
