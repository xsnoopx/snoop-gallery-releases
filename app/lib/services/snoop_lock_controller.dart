import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:aves/model/device.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/snoop_lock_service.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Snoop Gallery: state of the "Modo Privativo" (presentation lock).
///
/// The padlock in the home app bar pins the app with the platform screen pinning API. Leaving the
/// mode requires the app specific PIN, or the device credential once [maxAttempts] are exhausted.
class SnoopLockController extends ChangeNotifier {
  static const maxAttempts = 5;
  static const _pinHashKey = 'snoop.lock.pin.hash';
  static const _pinSaltKey = 'snoop.lock.pin.salt';
  static const _scopeKey = 'snoop.lock.scope';
  static const _foldersKey = 'snoop.lock.folders';
  static const _albumsKey = 'snoop.lock.albums';
  static const _lockOnViewerKey = 'snoop.lock.on.viewer';
  static const _hashRounds = 6000;

  final SnoopLockService _service = SnoopLockService();

  final LocalAuthentication _auth = LocalAuthentication();

  bool _loaded = false;
  bool _active = false;
  SnoopLockState _state = SnoopLockState.empty;
  String _entryStatus = '';
  bool _hasDeviceCredential = false;
  int _failedAttempts = 0;
  String? _pinHash;
  String? _pinSalt;
  SnoopLockScope _scope = SnoopLockScope.general;
  Set<String> _folders = {};
  Set<String> _albums = {};
  bool _lockOnViewer = true;

  bool get isLoaded => _loaded;

  bool get isActive => _active;

  /// Platform view of the pinning: whether the app is really pinned right now and whether the
  /// device allows pinning at all.
  SnoopLockState get state => _state;

  bool get isPinned => _state.pinned;

  bool get pinningEnabled => _state.pinningEnabled;

  String get entryStatus => _entryStatus;

  bool get hasCustomPin => _pinHash != null && _pinSalt != null;

  int get failedAttempts => _failedAttempts;

  int get remainingAttempts => max(0, maxAttempts - _failedAttempts);

  /// The device credential (PIN/pattern/password/biometric) is always accepted as a fallback,
  /// as long as the phone itself is protected by one.
  bool get canUseDeviceCredential => _hasDeviceCredential;

  SnoopLockScope get scope => _scope;

  Set<String> get folders => _folders;

  Set<String> get albums => _albums;

  bool get lockOnViewer => _lockOnViewer;

  Future<void> load() async {
    if (_loaded) return;
    _pinHash = await securityService.readValue<String>(_pinHashKey);
    _pinSalt = await securityService.readValue<String>(_pinSaltKey);
    final scopeName = await securityService.readValue<String>(_scopeKey);
    _scope = SnoopLockScope.values.firstWhere((v) => v.name == scopeName, orElse: () => SnoopLockScope.general);
    _folders = _readSet(await securityService.readValue<String>(_foldersKey));
    _albums = _readSet(await securityService.readValue<String>(_albumsKey));
    _lockOnViewer = (await securityService.readValue<bool>(_lockOnViewerKey)) ?? true;
    _hasDeviceCredential = await _service.hasDeviceCredential();
    _state = await _service.state();
    _active = _state.locked;
    _loaded = true;
    notifyListeners();
  }

  /// Sets (or clears, when [pin] is null or empty) the app specific PIN.
  Future<void> setPin(String? pin) async {
    if (pin == null || pin.isEmpty) {
      _pinHash = null;
      _pinSalt = null;
      await securityService.writeValue<String>(_pinHashKey, null);
      await securityService.writeValue<String>(_pinSaltKey, null);
    } else {
      final salt = _randomSalt();
      final hash = _hash(pin, salt);
      _pinSalt = salt;
      _pinHash = hash;
      await securityService.writeValue<String>(_pinSaltKey, salt);
      await securityService.writeValue<String>(_pinHashKey, hash);
    }
    notifyListeners();
  }

  /// Whether the lock can be opened again: an app PIN is set, or the device has a credential.
  /// Without either of them activating the lock would trap the user in the lock screen.
  Future<bool> canProtect() async {
    await load();
    return hasCustomPin || await _service.hasDeviceCredential();
  }

  /// Turns the mode on. The platform pins the app (home/recents/notifications blocked) and hides
  /// the system bars, while the gallery stays on screen and fully usable.
  Future<bool> activate() async {
    _entryStatus = await _service.enter();
    _active = _service.isActive;
    _failedAttempts = 0;
    notifyListeners();
    _state = await _service.state();
    notifyListeners();
    if (_active) await applyFullscreen(true);
    return _active;
  }

  Future<bool> deactivate() async {
    final ok = await _service.exit();
    _active = false;
    _failedAttempts = 0;
    _state = await _service.state();
    notifyListeners();
    await applyFullscreen(false);
    return ok;
  }

  /// Hides (or brings back) the status and navigation bars.
  ///
  /// The platform pinning already drops the status bar; going immersive too keeps the app edge to
  /// edge so the gallery reads as one full screen surface while the mode is on.
  Future<void> applyFullscreen(bool locked) async {
    try {
      if (locked) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      } else if (device.supportEdgeToEdgeUIMode) {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      } else {
        await SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
      }
    } catch (_) {
      // the window may be gone already; nothing to restore
    }
  }

  /// Re-reads the pinning state (the system confirms it asynchronously).
  Future<void> refreshState() async {
    final next = await _service.state();
    _state = next;
    if (next.locked) _active = true;
    notifyListeners();
  }

  /// Asks the platform to pin the app again, e.g. after the user enabled screen pinning.
  Future<bool> pinNow() async {
    _entryStatus = await _service.pin();
    await refreshState();
    return isPinned;
  }

  Future<void> openPinningSettings() => _service.openPinningSettings();

  /// Checks the app specific PIN without leaving the locked mode.
  ///
  /// The mode protects the app in the background: coming back from the launcher
  /// asks for the PIN again, while the protection stays on.
  Future<bool> unlockSession(String pin) async {
    if (!hasCustomPin) return unlockSessionWithDeviceCredential();
    if (_hash(pin, _pinSalt!) == _pinHash) {
      _failedAttempts = 0;
      notifyListeners();
      return true;
    }
    if (_failedAttempts < maxAttempts) {
      _failedAttempts++;
      notifyListeners();
    }
    return false;
  }

  /// Whether this device offers biometrics (fingerprint/face) to unlock.
  Future<bool> canUseBiometric() async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      if (!await _auth.canCheckBiometrics) return false;
      // hardware on board but nothing enrolled shows a prompt that never succeeds
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Biometric check without leaving the locked mode.
  Future<bool> unlockSessionWithBiometric({String reason = 'Desbloquear o Snoop Gallery'}) async {
    try {
      final ok = await _auth.authenticate(localizedReason: reason);
      if (ok) {
        _failedAttempts = 0;
        notifyListeners();
      }
      return ok;
    } on PlatformException {
      return false;
    }
  }

  /// Device credential check without leaving the locked mode.
  Future<bool> unlockSessionWithDeviceCredential() async {
    if (!canUseDeviceCredential) return false;
    final ok = await _service.verifyDeviceCredential();
    if (ok) {
      _failedAttempts = 0;
      notifyListeners();
    }
    return ok;
  }

  /// Verifies the app specific PIN. On success the app leaves the locked mode.
  Future<bool> tryUnlock(String pin) async {
    final ok = await unlockSession(pin);
    if (ok) await deactivate();
    return ok;
  }

  /// Biometric fallback that also leaves the locked mode.
  Future<bool> unlockWithBiometric({String reason = 'Desbloquear o Snoop Gallery'}) async {
    final ok = await unlockSessionWithBiometric(reason: reason);
    if (ok) await deactivate();
    return ok;
  }

  /// Device credential fallback that also leaves the locked mode.
  Future<bool> unlockWithDeviceCredential() async {
    final ok = await unlockSessionWithDeviceCredential();
    if (ok) await deactivate();
    return ok;
  }

  Future<void> setScope(SnoopLockScope scope) async {
    _scope = scope;
    await securityService.writeValue<String>(_scopeKey, scope.name);
    notifyListeners();
  }

  Future<void> setFolders(Set<String> folders) async {
    _folders = folders;
    await securityService.writeValue<String>(_foldersKey, jsonEncode(folders.toList()));
    notifyListeners();
  }

  Future<void> setAlbums(Set<String> albums) async {
    _albums = albums;
    await securityService.writeValue<String>(_albumsKey, jsonEncode(albums.toList()));
    notifyListeners();
  }

  Future<void> setLockOnViewer(bool value) async {
    _lockOnViewer = value;
    await securityService.writeValue<bool>(_lockOnViewerKey, value);
    notifyListeners();
  }

  static Set<String> _readSet(String? json) {
    if (json == null || json.isEmpty) return {};
    try {
      final decoded = jsonDecode(json);
      if (decoded is List) return decoded.whereType<String>().toSet();
    } on FormatException {
      // ignore corrupted value
    }
    return {};
  }

  String _randomSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }

  String _hash(String pin, String salt) {
    var digest = sha256.convert(utf8.encode('$salt|$pin|snoop-gallery'));
    final saltBytes = utf8.encode(salt);
    for (var i = 0; i < _hashRounds; i++) {
      digest = sha256.convert(<int>[...digest.bytes, ...saltBytes]);
    }
    return base64Encode(digest.bytes);
  }
}

final SnoopLockController snoopLock = SnoopLockController();

/// Where the padlock is allowed to act.
enum SnoopLockScope { general, folders, albums }
