import 'dart:async';

import 'package:aves/model/device.dart';
import 'package:aves/services/snoop_lock_controller.dart';
import 'package:aves/widgets/snoop/snoop_settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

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
    if (!mounted) return;
    // Snoop Gallery: tapping the padlock locks right away. The lock page takes over the
    // whole screen, blocks the gallery behind it, and captures stay blocked with FLAG_SECURE.
    messenger?.hideCurrentSnackBar();
    Navigator.of(context, rootNavigator: true).push(SnoopLockPage.route());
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
      ok = await snoopLock
          .unlockSessionWithBiometric()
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
    // full screen lock: the status/navigation bars are hidden while the page is up
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    // the lock screen owns the whole screen: hide any snack bar left behind
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    });
  }

  @override
  void dispose() {
    // give the bars back to the gallery in whatever mode the device supports
    if (device.supportEdgeToEdgeUIMode) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
    }
    super.dispose();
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
