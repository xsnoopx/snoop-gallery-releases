import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:aves/services/common/channel.dart';
import 'package:aves/services/common/services.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Uma versão nova publicada no GitHub Releases do Snoop Gallery.
class SnoopUpdate {
  final String version;
  final String? notes;
  final String? url;
  final int? size;

  const new({required this.version, this.notes, this.url, this.size});

  @override
  String toString() => 'SnoopUpdate(version=$version, size=$size)';
}

/// Verifica, baixa e instala atualizações do Snoop Gallery sem passar pela Play Store.
///
/// A checagem conversa com `snoop-apps.pages.dev/api/gallery-update`, que resolve o
/// release mais recente do repositório privado no servidor (o token nunca vem pro app).
/// O download continua por `/dl/gallery` e a instalação é feita pela intent do Android.
class SnoopUpdateService {
  static const _endpoint = 'https://snoop-apps.pages.dev/api/gallery-update';
  static const _channel = AvesMethodChannel('snoop/update');

  static const _timeout = Duration(seconds: 20);

  Future<String?> _currentVersion() async {
    try {
      final info = await deviceService.getPackageInfo();
      return info.version;
    } catch (e) {
      debugPrint('SnoopUpdate: failed to read package info, error=$e');
      return null;
    }
  }

  Future<bool> _isArm64() async {
    try {
      final info = await deviceService.getAndroidInfo();
      return info.supportedAbis.any((v) => v.contains('arm64'));
    } catch (e) {
      debugPrint('SnoopUpdate: failed to read ABI, error=$e');
      return false;
    }
  }

  /// Retorna a atualização disponível, ou `null` quando já está na última versão.
  Future<SnoopUpdate?> check() async {
    final current = await _currentVersion();
    if (current == null) return null;

    final http.Response res;
    try {
      res = await http.get(Uri.parse(_endpoint), headers: {'Accept': 'application/json'}).timeout(_timeout);
    } catch (e) {
      debugPrint('SnoopUpdate: check failed, error=$e');
      return null;
    }
    if (res.statusCode != 200) {
      debugPrint('SnoopUpdate: check status=${res.statusCode}');
      return null;
    }

    final Map<String, dynamic> data;
    try {
      data = json.decode(res.body) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('SnoopUpdate: invalid payload, error=$e');
      return null;
    }

    final latest = (data['version'] as String?)?.trim();
    if (latest == null || latest.isEmpty) return null;
    if (!_isNewer(latest, current)) {
      debugPrint('SnoopUpdate: up to date, current=$current latest=$latest');
      return null;
    }

    final arm64 = data['arm64'] as Map<String, dynamic>?;
    final universal = data['universal'] as Map<String, dynamic>?;
    final chosen = (await _isArm64() ? (arm64 ?? universal) : (universal ?? arm64));
    if (chosen == null) return null;

    return SnoopUpdate(
      version: latest,
      notes: data['notes'] as String?,
      url: chosen['url'] as String?,
      size: (chosen['size'] as num?)?.toInt(),
    );
  }

  /// Baixa o APK para o cache do app e devolve o caminho do arquivo.
  Future<String?> download(SnoopUpdate update, {ValueChanged<double>? onProgress}) async {
    final url = update.url;
    if (url == null) return null;
    final base = url.startsWith('http') ? url : 'https://snoop-apps.pages.dev$url';

    final cacheDir = Directory('${await storageService.getExternalCacheDirectory()}/updates');
    await cacheDir.create(recursive: true);

    // limpa APKs antigos antes de baixar o novo
    try {
      await for (final entity in cacheDir.list()) {
        if (entity is File && entity.path.endsWith('.apk')) {
          await entity.delete();
        }
      }
    } catch (e) {
      debugPrint('SnoopUpdate: failed to clean cache, error=$e');
    }

    final file = File('${cacheDir.path}/SnoopGallery-${update.version}.apk');
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(base));
      final response = await client.send(request).timeout(_timeout);
      if (response.statusCode != 200) {
        debugPrint('SnoopUpdate: download status=${response.statusCode}');
        return null;
      }
      final total = response.contentLength ?? update.size ?? 0;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) onProgress?.call(received / total);
        }
      } finally {
        await sink.flush();
        await sink.close();
      }
      if (received <= 0) return null;
      debugPrint('SnoopUpdate: downloaded ${file.path} bytes=$received');
      return file.path;
    } catch (e) {
      debugPrint('SnoopUpdate: download failed, error=$e');
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
      return null;
    } finally {
      client.close();
    }
  }

  /// Lança o instalador do Android para o APK já baixado.
  Future<String> install(String path) async {
    try {
      final result = await _channel.invokeMethod<String>('install', {'path': path});
      return result ?? 'error';
    } catch (e) {
      debugPrint('SnoopUpdate: install failed, error=$e');
      return 'error';
    }
  }

  Future<bool> canInstall() async {
    try {
      return await _channel.invokeMethod<bool>('canInstall') ?? false;
    } catch (e) {
      return false;
    }
  }

  Future<void> openInstallSettings() async {
    try {
      await _channel.invokeMethod('openInstallSettings');
    } catch (e) {
      debugPrint('SnoopUpdate: failed to open install settings, error=$e');
    }
  }

  static bool _isNewer(String latest, String current) {
    final a = _parse(latest), b = _parse(current);
    for (var i = 0; i < a.length || i < b.length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  static List<int> _parse(String version) => version
      .split('+')
      .first
      .split('.')
      .map((v) => int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      .toList();
}

final snoopUpdateService = SnoopUpdateService();
