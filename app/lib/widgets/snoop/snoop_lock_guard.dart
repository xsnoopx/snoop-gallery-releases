import 'dart:async';

import 'package:aves/services/snoop_lock_controller.dart';
import 'package:flutter/widgets.dart';

/// Snoop Gallery: keeps the "Modo Privativo" alive while the app is in use.
///
/// Turning the padlock on pins the app, hides the system bars and blocks captures, but the
/// gallery is never covered: it stays on screen and fully usable. This guard only refreshes that
/// state (and asks the platform to pin again when the pin was dropped) on the way back to the
/// foreground.
class SnoopLockGuard extends StatefulWidget {
  const SnoopLockGuard({super.key, required this.child});

  final Widget child;

  @override
  State<SnoopLockGuard> createState() => _SnoopLockGuardState();
}

class _SnoopLockGuardState extends State<SnoopLockGuard> with WidgetsBindingObserver {
  bool _wasPinned = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(_keepLocked());
  }

  Future<void> _keepLocked() async {
    if (!snoopLock.isActive) {
      _wasPinned = false;
      return;
    }
    await snoopLock.refreshState();
    if (!snoopLock.isActive) return;
    await snoopLock.applyFullscreen(true);
    // a call or the system itself can drop the pin: put it back, still without covering the gallery
    if (snoopLock.pinningEnabled && !snoopLock.isPinned && _wasPinned) {
      await snoopLock.pinNow();
    }
    _wasPinned = snoopLock.isPinned;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
