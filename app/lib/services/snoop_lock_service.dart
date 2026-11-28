import 'package:aves/services/common/channel.dart';
import 'package:flutter/services.dart';

/// Snoop Gallery: platform bridge for the "Modo Privativo" (lock task / screen pinning) mode.
class SnoopLockService {
  static const _platform = AvesMethodChannel('snoop/lock');

  static const statusRequested = 'requested';
  static const statusNeedsPinning = 'needs-pinning';
  static const statusUnsupported = 'unsupported';
  static const statusError = 'error';

  bool _active = false;

  bool get isActive => _active;

  /// Turns the mode on. Returns the platform status: `requested` when the pin was asked for,
  /// `needs-pinning` when the user must enable screen pinning in the system settings first.
  Future<String> enter() async {
    final status = await _invoke<String>('enter') ?? statusError;
    _active = status != statusError && status != statusUnsupported;
    return status;
  }

  Future<bool> exit() async {
    final ok = await _invoke<bool>('exit') ?? false;
    if (ok) _active = false;
    return ok;
  }

  /// Retries only the pinning request, for when the user just enabled it.
  Future<String> pin() async => await _invoke<String>('pin') ?? statusError;

  Future<SnoopLockState> state() async {
    final map = await _invoke<Map<Object?, Object?>>('status');
    if (map == null) return SnoopLockState.empty;
    _active = map['locked'] == true;
    return SnoopLockState(
      locked: map['locked'] == true,
      pinned: map['pinned'] == true,
      pinningEnabled: map['pinningEnabled'] == true,
    );
  }

  Future<bool> pinningEnabled() async => await _invoke<bool>('pinningEnabled') ?? false;

  Future<void> openPinningSettings() async {
    await _invoke<bool>('openPinningSettings');
  }

  /// Blocks screenshots, screen recording and the recents thumbnail.
  Future<void> setSecure(bool secure) async {
    await _invoke<bool>('setSecure', {'secure': secure});
  }

  /// Whether the device has a PIN/pattern/password to fall back to.
  Future<bool> hasDeviceCredential() async => await _invoke<bool>('deviceCredentialSet') ?? false;

  /// Opens the system credential prompt and completes with true only when it is confirmed.
  Future<bool> verifyDeviceCredential({
    String title = 'Modo Privativo',
    String subtitle = 'Confirme para sair do modo privativo',
  }) async =>
      await _invoke<bool>('verifyDeviceCredential', {'title': title, 'subtitle': subtitle}) ?? false;

  Future<T?> _invoke<T>(String method, [Map<String, Object?>? args]) async {
    try {
      return await _platform.invokeMethod<T>(method, args);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

/// Whether the OS is currently keeping the app pinned, and whether it can do that at all.
class SnoopLockState {
  const SnoopLockState({required this.locked, required this.pinned, required this.pinningEnabled});

  final bool locked;
  final bool pinned;
  final bool pinningEnabled;

  static const empty = SnoopLockState(locked: false, pinned: false, pinningEnabled: false);
}