import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/stencil_design.dart';
import '../rendering/stencil_renderer.dart';

enum ExportQuality {
  standard(2400),
  high(4800);

  const ExportQuality(this.width);

  /// Output width in pixels (height follows the design's aspect ratio).
  final int width;

  static ExportQuality fromName(String? n) =>
      values.firstWhere((q) => q.name == n, orElse: () => ExportQuality.high);
}

enum ShareTarget { system, whatsapp, telegram }

enum GallerySaveResult { success, permissionDenied, notEnoughSpace, failed }

/// Renders designs to PNG and hands them to the gallery or other apps.
class ExportService {
  static const _channel = MethodChannel('tj.trafaret/share');

  static const _packages = {
    ShareTarget.whatsapp: ['com.whatsapp', 'com.whatsapp.w4b'],
    ShareTarget.telegram: [
      'org.telegram.messenger',
      'org.telegram.messenger.web',
      'org.thunderdog.challegram',
    ],
  };

  /// Encodes [design] as PNG bytes. When [transparent] is set the background
  /// is omitted regardless of the design's mode.
  Future<Uint8List> renderPng(
    StencilDesign design, {
    ExportQuality quality = ExportQuality.high,
    bool? transparent,
  }) async {
    final d = transparent == null
        ? design
        : design.copyWith(
            backgroundMode: transparent
                ? BackgroundMode.transparent
                : BackgroundMode.solid,
          );
    final image = await StencilRenderer.renderImage(d, quality.width);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('PNG encoding failed');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  String fileNameFor(StencilDesign d) {
    final t = d.number;
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return 'trafaret_${t}_$stamp';
  }

  Future<File> writeTemp(Uint8List bytes, String baseName) async {
    final dir = await getTemporaryDirectory();
    final folder = Directory('${dir.path}/exports');
    if (!folder.existsSync()) folder.createSync(recursive: true);
    // Remove old exports so the cache does not grow indefinitely.
    for (final f in folder.listSync()) {
      try {
        if (f is File &&
            DateTime.now().difference(f.statSync().modified).inHours > 1) {
          f.deleteSync();
        }
      } catch (_) {}
    }
    final file = File('${folder.path}/$baseName.png');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Web: there is no file system or gallery. Opens the system share sheet
  /// (iPhone: "Save Image") and falls back to a download.
  Future<void> shareBytes(
    Uint8List bytes,
    String baseName, {
    ui.Rect? origin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png')],
        fileNameOverrides: ['$baseName.png'],
        sharePositionOrigin: origin,
      ),
    );
  }

  Future<GallerySaveResult> saveToGallery(
    Uint8List bytes,
    String baseName,
  ) async {
    try {
      if (!await Gal.hasPermission(toAlbum: true)) {
        final granted = await Gal.requestPermission(toAlbum: true);
        if (!granted) return GallerySaveResult.permissionDenied;
      }
      await Gal.putImageBytes(bytes, album: 'Trafaret', name: baseName);
      return GallerySaveResult.success;
    } on GalException catch (e) {
      debugPrint('Gallery save failed: ${e.type}');
      switch (e.type) {
        case GalExceptionType.permissionDenied:
          return GallerySaveResult.permissionDenied;
        case GalExceptionType.notEnoughSpace:
          return GallerySaveResult.notEnoughSpace;
        default:
          return GallerySaveResult.failed;
      }
    } catch (e) {
      debugPrint('Gallery save failed: $e');
      return GallerySaveResult.failed;
    }
  }

  /// Shares a PNG file. For WhatsApp/Telegram on Android the app is opened
  /// directly when installed; otherwise (and on iOS) the system share sheet
  /// is shown, where both apps appear as targets.
  Future<void> share(
    File file, {
    ShareTarget target = ShareTarget.system,
    String? text,
    ui.Rect? origin,
  }) async {
    if (target != ShareTarget.system && Platform.isAndroid) {
      for (final pkg in _packages[target]!) {
        try {
          final ok = await _channel.invokeMethod<bool>('shareToPackage', {
            'path': file.path,
            'package': pkg,
            'mime': 'image/png',
          });
          if (ok == true) return;
        } on PlatformException catch (e) {
          debugPrint('Direct share failed: $e');
        } on MissingPluginException {
          break;
        }
      }
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: text,
        sharePositionOrigin: origin,
      ),
    );
  }
}
