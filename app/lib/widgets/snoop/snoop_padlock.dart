import 'dart:async';

import 'package:aves/services/snoop_lock_controller.dart';
import 'package:aves/widgets/snoop/snoop_settings.dart';
import 'package:material_ui/material_ui.dart';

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
  Timer? _pinWatch;
  bool _hintShown = false;

  @override
  void initState() {
    super.initState();
    snoopLock.load();
  }

  @override
  void dispose() {
    _pinWatch?.cancel();
    super.dispose();
  }

  Future<void> _toggle() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    await snoopLock.load();
    if (snoopLock.isActive) {
      final unlocked = await showSnoopUnlockSheet(context);
      if (unlocked) {
        messenger?.showSnackBar(const SnackBar(content: Text('Modo Privativo desativado')));
      }
      return;
    }
    if (!await snoopLock.canProtect()) {
      // nothing to confirm yet: send the user straight to the lock settings so the
      // padlock never dead-ends on a snack bar
      messenger?.showSnackBar(const SnackBar(content: Text('Crie a senha do cadeado para ativar o Modo Privativo')));
      if (mounted) {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: SnoopLockSettingsPage.routeName),
            builder: (_) => const SnoopLockSettingsPage(),
          ),
        );
      }
      return;
    }
    final ok = await snoopLock.activate();
    if (!ok) {
      messenger?.showSnackBar(const SnackBar(content: Text('Não foi possível ativar o Modo Privativo')));
      return;
    }
    // Snoop Gallery: tapping the padlock keeps the gallery on screen and usable. The platform
    // pins the app and hides the system bars, so Home, recents and the notification shade are
    // blocked; the only way out is tapping the padlock again and confirming the auth.
    _watchPinning();
    // the pin only lands after the system dialog: wait for it so a fast confirmation never shows
    // the "confirm the dialog" hint
    for (var i = 0; i < 8 && snoopLock.isActive && !snoopLock.isPinned; i++) {
      await Future.delayed(const Duration(milliseconds: 400));
      await snoopLock.refreshState();
    }
    if (!mounted) return;
    messenger?.hideCurrentSnackBar();
    if (snoopLock.isPinned) {
      messenger?.showSnackBar(const SnackBar(content: Text('Modo Privativo ativo: toque no cadeado para sair')));
    } else if (!snoopLock.pinningEnabled) {
      messenger?.showSnackBar(
        SnackBar(
          content: const Text('Ative "Fixar tela" no Android para bloquear Home e notificações'),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(label: 'Ajustes', onPressed: () => unawaited(snoopLock.openPinningSettings())),
        ),
      );
    } else {
      _hintShown = true;
      messenger?.showSnackBar(
        SnackBar(
          content: const Text('Confirme "Fixar" no aviso do Android para bloquear Home e notificações'),
          duration: const Duration(seconds: 8),
          action: SnackBarAction(label: 'Fixar agora', onPressed: () => unawaited(snoopLock.pinNow())),
        ),
      );
    }
  }

  /// The system confirms the pin asynchronously (and the user may take a while in the
  /// "Fixar app?" dialog), so the state is polled until the app is really pinned.
  void _watchPinning() {
    _pinWatch?.cancel();
    _pinWatch = Timer.periodic(const Duration(seconds: 2), (timer) async {
      if (!mounted || !snoopLock.isActive || !snoopLock.pinningEnabled) {
        timer.cancel();
        return;
      }
      await snoopLock.refreshState();
      if (snoopLock.isPinned) {
        timer.cancel();
        if (_hintShown) {
          _hintShown = false;
          if (mounted) ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
        }
      }
    });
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
  // `_busy` only gates the PIN submit, so a hanging biometric prompt can never lock the keypad
  bool _busy = false;
  bool _authing = false;
  bool _bioAvailable = false;
  bool _bioPrompted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final available = await snoopLock.canUseBiometric();
      if (!mounted) return;
      setState(() => _bioAvailable = available);
      // the biometric prompt comes up right away; cancelling it leaves the PIN/keypad below
      if (available && !_bioPrompted && !_authing) {
        _bioPrompted = true;
        // fire and forget: the keypad stays usable while the prompt is up
        unawaited(_useBiometric());
      }
    });
  }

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

  Future<void> _useBiometric() async {
    if (_authing || _busy) return;
    setState(() {
      _authing = true;
      _error = null;
    });
    var ok = false;
    try {
      // a biometry-less device can leave the prompt pending forever: never hang the sheet
      ok = await (widget.leaveMode ? snoopLock.unlockWithBiometric() : snoopLock.unlockSessionWithBiometric())
          .timeout(const Duration(seconds: 45), onTimeout: () => false);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _authing = false;
    });
  }

  Future<void> _useDeviceCredential() async {
    if (_authing || _busy) return;
    setState(() {
      _authing = true;
      _error = null;
    });
    var ok = false;
    try {
      ok = widget.leaveMode ? await snoopLock.unlockWithDeviceCredential() : await snoopLock.unlockSessionWithDeviceCredential();
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _authing = false;
      _error = 'Não foi possível confirmar a senha do celular.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasPin = snoopLock.hasCustomPin;
    final canDevice = snoopLock.canUseDeviceCredential;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Container(
          margin: const EdgeInsets.all(10),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                hasPin ? 'Digite a senha do cadeado ou use a biometria' : 'Confirme a biometria ou a senha do celular',
                style: const TextStyle(color: _dim, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: _danger, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 18),
              if (_bioAvailable) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: (_busy || _authing) ? null : _useBiometric,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Desbloquear com biometria'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: Colors.black,
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (hasPin) ...[
                _buildDots(),
                const SizedBox(height: 14),
                _buildKeypad(),
                const SizedBox(height: 10),
              ],
              if (canDevice)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: (_busy || _authing) ? null : _useDeviceCredential,
                    icon: const Icon(Icons.password),
                    label: const Text('Usar a senha do celular'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                  ),
                ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Continuar bloqueado', style: TextStyle(color: _dim)),
              ),
            ],
          ),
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

