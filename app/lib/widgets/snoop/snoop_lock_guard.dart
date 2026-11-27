import 'package:aves/services/snoop_lock_controller.dart';
import 'package:aves/widgets/snoop/snoop_padlock.dart';
import 'package:material_ui/material_ui.dart';

/// Snoop Gallery: keeps the "Modo Privativo" protection on while the app is in use.
///
/// Captures are already blocked by the platform as soon as the mode is active
/// (`SnoopLockHandler` sets `FLAG_SECURE`). This guard adds the session lock:
/// when the app goes to the background and comes back, the gallery is covered by
/// [SnoopLockPage] until the PIN (or the device credential) is confirmed.
class SnoopLockGuard extends StatefulWidget {
  const SnoopLockGuard({super.key, required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<SnoopLockGuard> createState() => _SnoopLockGuardState();
}

class _SnoopLockGuardState extends State<SnoopLockGuard> with WidgetsBindingObserver {
  bool _leftForeground = false;
  bool _lockRouteOpen = false;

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
    switch (state) {
      case .paused || .hidden:
        _leftForeground = true;
      case .resumed:
        if (_leftForeground) {
          _leftForeground = false;
          _lock();
        }
      default:
        break;
    }
  }

  void _lock() {
    if (!snoopLock.isActive || _lockRouteOpen) return;
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null) return;
    _lockRouteOpen = true;
    navigator.push(SnoopLockPage.route()).whenComplete(() => _lockRouteOpen = false);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
