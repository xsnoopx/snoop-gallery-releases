import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:aves/model/entry/entry.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/media/enums.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

/// Snoop Gallery: image tools that create a new file from the selection.
///
/// The processing happens in a background isolate, as decoding a photo with
/// `package:image` is too slow to run on the UI thread.

const _jpegQualityMin = 60, _jpegQualityMax = 95;

Uint8List? _resizeTask((Uint8List, double, int) args) {
  final (bytes, scale, quality) = args;
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  var image = img.bakeOrientation(decoded);
  final width = math.max(1, (image.width * scale).round());
  final height = math.max(1, (image.height * scale).round());
  image = img.copyResize(image, width: width, height: height, interpolation: img.Interpolation.cubic);
  return Uint8List.fromList(img.encodeJpg(image, quality: quality));
}

/// Saves [bytes] next to [reference], so that it lands in the same album.
///
/// Defaults to JPEG; pass a [mimeType] to write PNG (used for transparent
/// collages, where the EXIF block would be meaningless anyway).
Future<bool> saveSnoopImage(AvesEntry reference, {required String basename, required Uint8List bytes, String? mimeType}) async {
  final isPng = mimeType != null && mimeType.contains('png');
  final fields = await mediaEditService.captureFrame(
    reference,
    desiredName: basename,
    mimeType: mimeType,
    exif: isPng
        ? const <String, Object>{}
        : <String, Object>{
            'dateTimeMillis': DateTime.now().millisecondsSinceEpoch,
          },
    bytes: bytes,
    destinationAlbum: _snoopDestinationAlbum(reference),
    nameConflictStrategy: NameConflictStrategy.rename,
  );
  return fields.isNotEmpty;
}

/// Picks the album for a new Snoop file: the source album when it is a real
/// sub directory, otherwise the standard Pictures folder. Saving straight into
/// a storage root fails on the native side.
String _snoopDestinationAlbum(AvesEntry reference) {
  String trim(String path) {
    var result = path;
    while (result.length > 1 && (result.endsWith('/') || result.endsWith(r'\'))) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  final album = reference.directory;
  if (album != null && album.isNotEmpty) {
    final normalized = trim(album);
    if (normalized.isNotEmpty && normalized != trim(androidFileUtils.primaryStorage)) return normalized;
  }
  return androidFileUtils.picturesPath;
}

Future<Uint8List?> resizeSnoopImage(AvesEntry entry, {required double scale, required int quality}) async {
  final bytes = await readSnoopEntryBytes(entry);
  if (bytes == null) return null;
  if (scale >= 0.999 && quality >= _jpegQualityMax) return bytes;
  return compute(_resizeTask, (bytes, scale, quality));
}

/// Reads the original bytes of a local entry (contents from SAF providers are not supported).
Future<Uint8List?> readSnoopEntryBytes(AvesEntry entry) async {
  try {
    final path = entry.path;
    if (path == null) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}

class SnoopResizeDialog extends StatefulWidget {
  const SnoopResizeDialog({super.key, required this.width, required this.height});

  final int width, height;

  static const routeName = 'snoop-resize';

  @override
  State<SnoopResizeDialog> createState() => _SnoopResizeDialogState();
}

class _SnoopResizeDialogState extends State<SnoopResizeDialog> {
  double _scale = 0.5;
  int _quality = 88;

  @override
  Widget build(BuildContext context) {
    final width = math.max(1, (widget.width * _scale).round());
    final height = math.max(1, (widget.height * _scale).round());
    return AlertDialog(
      title: const Text('Ajustar tamanho'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${widget.width} × ${widget.height}  →  $width × $height'),
          const SizedBox(height: 8),
          Text('Escala ${(_scale * 100).round()}%'),
          Slider(
            value: _scale,
            min: 0.1,
            max: 1,
            divisions: 18,
            label: '${(_scale * 100).round()}%',
            onChanged: (v) => setState(() => _scale = v),
          ),
          const SizedBox(height: 8),
          Text('Qualidade $_quality'),
          Slider(
            value: _quality.toDouble(),
            min: _jpegQualityMin.toDouble(),
            max: _jpegQualityMax.toDouble(),
            divisions: _jpegQualityMax - _jpegQualityMin,
            label: '$_quality',
            onChanged: (v) => setState(() => _quality = v.round()),
          ),
          Text('O arquivo original é mantido, uma cópia é criada.'),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((_scale, _quality)),
          child: const Text('Criar cópia'),
        ),
      ],
    );
  }
}