import 'package:aves/services/common/channel.dart';
import 'package:flutter/services.dart';

/// Snoop Gallery: platform bridge for the "Modo Privativo" (screen pinning) mode.
class SnoopLockService {
  static const _platform = AvesMethodChannel('snoop/lock');

  bool _active = false;

  bool get isActive => _active;

  Future<bool> enter() async {
    final ok = await _invoke<bool>('enter') ?? false;
    _active = ok;
    return ok;
  }

  Future<bool> exit() async {
    final ok = await _invoke<bool>('exit') ?? false;
    if (ok) _active = false;
    return ok;
  }

  Future<bool> refresh() async {
    _active = await _invoke<bool>('status') ?? false;
    return _active;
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