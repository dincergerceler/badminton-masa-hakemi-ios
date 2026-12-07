import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'badminton_core.dart';
import 'school_sports_mode.dart';
import 'team_match_model.dart';

class StorageService {
  Future<Directory> _dataDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}${Platform.pathSeparator}BadmintonMasaHakemi');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _fileForCategory(String category, {String filePrefix = ''}) async {
    final dir = await _dataDir();
    return File('${dir.path}${Platform.pathSeparator}${filePrefix}turnuva_${catSlug(category)}.json');
  }

  Future<Map<String, Tournament>> loadAllCategories({
    List<String> categories = kCategories,
    int defaultGroups = 8,
    int defaultGroupSize = 4,
    String filePrefix = '',
  }) async {
    final map = <String, Tournament>{};
    for (final cat in categories) {
      final file = await _fileForCategory(cat, filePrefix: filePrefix);
      final tmpFile = File('${file.path}.tmp');
      if (await tmpFile.exists()) {
        try {
          await tmpFile.delete();
        } catch (_) {}
      }
      if (await file.exists()) {
        try {
          final raw = await file.readAsString();
          final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
          map[cat] = Tournament.fromJson(jsonMap, fallbackCategory: cat);
          continue;
        } catch (_) {}
      }
      map[cat] = Tournament(
        category: cat,
        nGroups: defaultGroups,
        groupSize: defaultGroupSize,
        sharedThirds: true,
      );
    }
    return map;
  }

  Future<void> loadSchoolRosters() async {
    try {
      final dir = await _dataDir();
      final file = File('${dir.path}${Platform.pathSeparator}okul_sporlari_kadrolar.json');
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          SchoolSportsStore.importAll(decoded);
        } else if (decoded is Map) {
          SchoolSportsStore.importAll(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (_) {}
  }

  Future<void> saveSchoolRosters() async {
    try {
      final dir = await _dataDir();
      final file = File('${dir.path}${Platform.pathSeparator}okul_sporlari_kadrolar.json');
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(SchoolSportsStore.exportAll()),
      );
      await saveSchoolTeamMatches();
    } catch (_) {}
  }

  Future<void> loadSchoolTeamMatches() async {
    try {
      final dir = await _dataDir();
      final file = File('${dir.path}${Platform.pathSeparator}okul_sporlari_eslestirmeler.json');
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          TeamMatchStore.importAll(decoded);
        } else if (decoded is Map) {
          TeamMatchStore.importAll(Map<String, dynamic>.from(decoded));
        }
      }
    } catch (_) {}
  }

  Future<void> saveSchoolTeamMatches() async {
    try {
      final dir = await _dataDir();
      final file = File('${dir.path}${Platform.pathSeparator}okul_sporlari_eslestirmeler.json');
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(TeamMatchStore.exportAll()),
      );
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> loadDrawSessions() async {
    try {
      final dir = await _dataDir();
      final file = File('${dir.path}${Platform.pathSeparator}draw_sessions.json');
      if (await file.exists()) {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<void> saveDrawSessions(Map<String, dynamic> data) async {
    try {
      final dir = await _dataDir();
      final file = File('${dir.path}${Platform.pathSeparator}draw_sessions.json');
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(data),
      );
    } catch (_) {}
  }

  Future<void> saveCategory(Tournament t, {String filePrefix = ''}) async {
    final file = await _fileForCategory(t.category, filePrefix: filePrefix);
    final parentDir = file.parent;
    if (!await parentDir.exists()) {
      await parentDir.create(recursive: true);
    }
    final payload = t.toPrettyJson();
    final tmpFile = File('${file.path}.tmp');

    try {
      await tmpFile.writeAsString(payload, flush: true);
      if (!await tmpFile.exists()) {
        await file.writeAsString(payload, flush: true);
        return;
      }

      bool renamed = false;
      for (int attempt = 0; attempt < 4; attempt++) {
        try {
          if (await file.exists()) {
            await file.delete();
          }
          if (await tmpFile.exists()) {
            await tmpFile.rename(file.path);
            renamed = true;
            break;
          }
        } catch (_) {
          await Future<void>.delayed(Duration(milliseconds: 35 * (attempt + 1)));
        }
      }

      if (!renamed) {
        await file.writeAsString(payload, flush: true);
        if (await tmpFile.exists()) {
          try {
            await tmpFile.delete();
          } catch (_) {}
        }
      }
    } catch (_) {
      try {
        await file.writeAsString(payload, flush: true);
      } catch (_) {}
    }
  }

  Future<void> saveAll(Map<String, Tournament> all, {String filePrefix = ''}) async {
    for (final t in all.values) {
      await saveCategory(t, filePrefix: filePrefix);
    }
  }

  /// Ani elektrik kesintisi veya bilgisayar kapanmasina karsi,
  /// once gecici (.tmp) dosyaya yazip sonra hedef dosyanin uzerine tasiyarak
  /// Belgeler\BadmintonMasaHakemi klasorune bozulmayan anlik tam yedek (Save) alir.
  Future<void> saveAutoBackupSnapshot({
    required String modeName,
    required Map<String, dynamic> payload,
  }) async {
    try {
      final dir = await _dataDir();
      final targetPath =
          '${dir.path}${Platform.pathSeparator}otomatik_yedek_$modeName.json';
      final prevPath =
          '${dir.path}${Platform.pathSeparator}otomatik_yedek_${modeName}_onceki.json';
      final tmpFile = File('$targetPath.tmp');
      final jsonText = const JsonEncoder.withIndent('  ').convert(payload);
      await tmpFile.writeAsString(jsonText, flush: true);

      final targetFile = File(targetPath);
      if (await targetFile.exists()) {
        final prevFile = File(prevPath);
        if (await prevFile.exists()) {
          await prevFile.delete();
        }
        await targetFile.rename(prevPath);
      }
      await tmpFile.rename(targetPath);
    } catch (_) {}
  }

  Future<String> dataFolderPath() async {
    final dir = await _dataDir();
    return dir.path;
  }
}
