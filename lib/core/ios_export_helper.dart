import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class CrossPlatformFileExporter {
  /// iOS ve Android'de uygulama dizinine yazip yerel Paylasim (Dosyalar, WhatsApp, AirDrop, Mail) penceresi acar;
  /// Windows/macOS'ta ise dosya kaydetme diyalogunu kullanir.
  static Future<void> exportTextFile({
    required BuildContext context,
    required String dialogTitle,
    required String fileName,
    required String extension,
    required String content,
    required String successPrefix,
  }) async {
    final normalizedName =
        fileName.toLowerCase().endsWith('.$extension') ? fileName : '$fileName.$extension';

    if (Platform.isIOS || Platform.isAndroid) {
      final dir = await getApplicationDocumentsDirectory();
      final exportDir = Directory('${dir.path}/BadmintonMasaHakemi/DisaAktarilanlar');
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }
      final file = File('${exportDir.path}/$normalizedName');
      await file.writeAsString(content, encoding: utf8, flush: true);

      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? (box.localToGlobal(Offset.zero) & box.size)
          : const Rect.fromLTWH(0, 0, 100, 100);

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: normalizedName,
        sharePositionOrigin: origin,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$successPrefix: $normalizedName')),
        );
      }
      return;
    }

    final outputPath = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: normalizedName,
      type: FileType.custom,
      allowedExtensions: [extension],
    );
    if (outputPath == null) return;

    final finalPath = outputPath.toLowerCase().endsWith('.$extension')
        ? outputPath
        : '$outputPath.$extension';

    await File(finalPath).writeAsString(content, encoding: utf8, flush: true);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$successPrefix: $finalPath')),
      );
    }
  }
}
