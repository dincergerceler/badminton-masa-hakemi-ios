import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'core/badminton_core.dart';
import 'core/school_sports_mode.dart';
import 'core/team_match_model.dart';
import 'core/embedded_logos.dart';
import 'core/pool_service.dart';
import 'core/pdf_service.dart';
import 'core/storage_service.dart';
import 'core/ios_export_helper.dart';
import 'ui/realistic_nav_icons.dart';
import 'ui/ui_template_shell.dart';
import 'ui/animated_category_icons.dart';
import 'ui/theme.dart';
import 'ui/splash_intro.dart';
import 'ui/tabs/info_tab.dart';
import 'ui/tabs/players_tab.dart';
import 'ui/tabs/matches_tab.dart';
import 'ui/tabs/standings_tab.dart';
import 'ui/tabs/referees_tab.dart';

const String kAppWindowTitle =
    'Badminton Masa Hakemi - Turnuva Yönetim Ve Hakemlik Sistemi';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BadmintonMasaHakemiApp());
}

class BadmintonMasaHakemiApp extends StatefulWidget {
  const BadmintonMasaHakemiApp({super.key});

  @override
  State<BadmintonMasaHakemiApp> createState() => _BadmintonMasaHakemiAppState();
}

class _BadmintonMasaHakemiAppState extends State<BadmintonMasaHakemiApp> {
  String _themeId = AppTheme.presets.first.id;
  String _uiTemplateId = AppUiTemplates.all.first.id;
  bool _showIntro = true;

  @override
  void initState() {
    super.initState();
    _loadSavedTheme();
  }

  Future<void> _loadSavedTheme() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final f = File('${dir.path}/BadmintonMasaHakemi/theme.txt');
      if (await f.exists()) {
        final saved = (await f.readAsString()).trim();
        if (AppTheme.presets.any((p) => p.id == saved) && mounted) {
          setState(() => _themeId = saved);
        }
      }
      final tf = File('${dir.path}/BadmintonMasaHakemi/ui_template.txt');
      if (await tf.exists()) {
        final savedTpl = (await tf.readAsString()).trim();
        if (AppUiTemplates.all.any((t) => t.id == savedTpl) && mounted) {
          setState(() => _uiTemplateId = savedTpl);
        }
      }
    } catch (_) {}
  }

  Future<void> _selectTheme(String id) async {
    setState(() => _themeId = id);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/BadmintonMasaHakemi');
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }
      await File('${folder.path}/theme.txt').writeAsString(id);
    } catch (_) {}
  }

  Future<void> _selectUiTemplate(String id) async {
    setState(() => _uiTemplateId = id);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/BadmintonMasaHakemi');
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }
      await File('${folder.path}/ui_template.txt').writeAsString(id);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final preset = AppTheme.byId(_themeId);
    final uiSpec = AppUiTemplates.byId(_uiTemplateId);
    final effectiveTheme = AppUiTemplates.applyToTheme(preset.build(), uiSpec);
    return MaterialApp(
      title: kAppWindowTitle,
      debugShowCheckedModeBanner: false,
      theme: effectiveTheme,
      home: _showIntro
          ? SplashIntroScreen(
              key: const ValueKey('splash_intro'),
              duration: const Duration(milliseconds: 5000),
              onFinished: () {
                if (mounted) setState(() => _showIntro = false);
              },
            )
          : HomeShell(
              key: const ValueKey('home_shell'),
              currentThemeId: _themeId,
              onSelectTheme: _selectTheme,
              currentUiTemplateId: _uiTemplateId,
              onSelectUiTemplate: _selectUiTemplate,
            ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final String currentThemeId;
  final ValueChanged<String> onSelectTheme;
  final String currentUiTemplateId;
  final ValueChanged<String> onSelectUiTemplate;

  const HomeShell({
    super.key,
    required this.currentThemeId,
    required this.onSelectTheme,
    required this.currentUiTemplateId,
    required this.onSelectUiTemplate,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _storage = StorageService();
  final _poolService = PoolService();
  TournamentMode _mode = TournamentMode.ilBirinciligi;
  Map<String, Tournament> _all = {};
  Map<String, Tournament> _schoolAll = {};
  Map<String, Tournament> _analigAll = {};
  String _currentCat = kCategories.first;
  int _navIndex = 2;
  int _dataVersion = 0;
  bool _loading = true;
  bool _showModeIntro = false;
  bool _modeIntroIsSchool = false;
  bool _modeIntroIsAnalig = false;
  int _modeIntroSeq = 0;
  bool _isFullscreen = false;

  List<String> get _activeCategories =>
      SchoolSportsStore.categoriesFor(_mode);

  Map<String, Tournament> get _activeMap {
    switch (_mode) {
      case TournamentMode.ilBirinciligi:
        return _all;
      case TournamentMode.okulSporlari:
        return _schoolAll;
      case TournamentMode.anadoluYildizlarLigi:
        return _analigAll;
    }
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final loaded = await _storage.loadAllCategories();
    final schoolMap = await _storage.loadAllCategories(
      categories: kSchoolSportsCategories,
      defaultGroups: 1,
      defaultGroupSize: 4,
    );
    final analigMap = await _storage.loadAllCategories(
      categories: kSchoolSportsCategories,
      defaultGroups: 1,
      defaultGroupSize: 4,
      filePrefix: 'analig_',
    );
    for (final t in schoolMap.values) {
      final adVal = (t.info['ad'] ?? '').trim();
      if (adVal.isEmpty || adVal == 'OKUL SPORLARI LİGİ') {
        t.info['ad'] = TournamentMode.okulSporlari.defaultTournamentName;
      }
    }
    for (final t in analigMap.values) {
      if ((t.info['ad'] ?? '').trim().isEmpty) {
        t.info['ad'] = TournamentMode.anadoluYildizlarLigi.defaultTournamentName;
      }
      if ((t.info['okul_set_sayisi'] ?? '').trim().isEmpty) {
        t.info['okul_set_sayisi'] = TournamentMode.anadoluYildizlarLigi.defaultSetPoints;
      }
    }
    await _storage.loadSchoolRosters();
    await _storage.loadSchoolTeamMatches();
    final savedDrawSessions = await _storage.loadDrawSessions();
    PlayersTab.importAllSessions(savedDrawSessions);
    await _syncInitialReferees(loaded, schoolMap, analigMap);
    setState(() {
      _all = loaded;
      _schoolAll = schoolMap;
      _analigAll = analigMap;
      _loading = false;
    });
  }

  void _onModeChanged(TournamentMode nextMode) {
    if (nextMode == _mode) return;
    final cats = SchoolSportsStore.categoriesFor(nextMode);
    if (nextMode.isTeamMode) {
      final targetTeamMap =
          nextMode == TournamentMode.okulSporlari ? _schoolAll : _analigAll;
      final sharedRefs = _current.hakemler
          .map((h) => RefereeEntry.fromJson(h.toJson()))
          .toList();
      for (final cat in cats) {
        final t = targetTeamMap.putIfAbsent(
          cat,
          () => Tournament(
            category: cat,
            nGroups: 1,
            groupSize: 4,
            sharedThirds: true,
            hakemler: sharedRefs
                .map((h) => RefereeEntry.fromJson(h.toJson()))
                .toList(),
          ),
        );
        if ((t.info['ad'] ?? '').trim().isEmpty &&
            nextMode.defaultTournamentName.isNotEmpty) {
          t.info['ad'] = nextMode.defaultTournamentName;
        }
        if ((t.info['okul_set_sayisi'] ?? '').trim().isEmpty) {
          t.info['okul_set_sayisi'] = nextMode.defaultSetPoints;
        }
      }
    }
    setState(() {
      _mode = nextMode;
      _currentCat = cats.first;
      _dataVersion++;
      _modeIntroIsSchool = nextMode == TournamentMode.okulSporlari;
      _modeIntroIsAnalig = nextMode == TournamentMode.anadoluYildizlarLigi;
      _showModeIntro = true;
      _modeIntroSeq++;
    });
  }

  Tournament get _current {
    final map = _activeMap;
    if (!map.containsKey(_currentCat)) {
      map[_currentCat] = Tournament(
        category: _currentCat,
        nGroups: _mode.isTeamMode ? 1 : 8,
        groupSize: 4,
      );
    }
    return map[_currentCat]!;
  }

  Future<void> _syncInitialReferees(
    Map<String, Tournament> ilMap,
    Map<String, Tournament> schoolMap,
    Map<String, Tournament> analigMap,
  ) async {
    final merged = <RefereeEntry>[];
    final seen = <String>{};
    bool removedDummy = false;
    for (final t in [...ilMap.values, ...schoolMap.values, ...analigMap.values]) {
      for (final h in t.hakemler) {
        final tcClean = h.tc.replaceAll(RegExp(r'\s+'), '');
        final adUp = h.ad.trim().toUpperCase();
        if (tcClean == '20122638240' || adUp == 'İUEİUE' || adUp == 'IUEIUE') {
          removedDummy = true;
          continue;
        }
        final key = '$tcClean|$adUp';
        if (key == '|' || seen.contains(key)) continue;
        seen.add(key);
        merged.add(RefereeEntry.fromJson(h.toJson()));
      }
    }
    for (final t in [...ilMap.values, ...schoolMap.values, ...analigMap.values]) {
      t.hakemler
        ..clear()
        ..addAll(merged.map((h) => RefereeEntry.fromJson(h.toJson())));
    }
    if (removedDummy) {
      await _storage.saveAll(ilMap);
      await _storage.saveAll(schoolMap);
      await _storage.saveAll(analigMap, filePrefix: 'analig_');
    }
  }

  Future<Map<String, dynamic>> _buildFullBackupPayload() async {
    final now = DateTime.now();
    final activeMap = _activeMap;
    final activeCats = _activeCategories;

    final categoriesJson = <String, dynamic>{};
    for (final entry in activeMap.entries) {
      categoriesJson[entry.key] = entry.value.toJson();
    }

    final drawSessionsJson = PlayersTab.exportSessionsForMode(_mode);

    final poolsJson = <String, dynamic>{};
    for (final cat in activeCats) {
      final pool = await _poolService.load(cat);
      poolsJson[cat] = pool.map((p) => p.toJson()).toList();
    }

    return <String, dynamic>{
      'format': 'badminton_masa_hakemi_full_backup_v2',
      'mode': _mode.name,
      'currentCategory': _currentCat,
      'exportedAt': now.toIso8601String(),
      'categories': categoriesJson,
      'pools': poolsJson,
      'drawSessions': drawSessionsJson,
      if (_mode.isTeamMode) ...{
        'schoolRosters': SchoolSportsStore.exportAll(),
        'schoolTeamMatches': TeamMatchStore.exportAll(),
      },
    };
  }

  bool _hasMeaningfulDataForCurrentMode() {
    for (final t in _activeMap.values) {
      final hasPlayer = t.players.any(
        (p) => p.ad.trim().isNotEmpty && !t.isBay(p.kura),
      );
      if (hasPlayer || t.results.isNotEmpty) {
        return true;
      }
    }

    final sessions = PlayersTab.exportSessionsForMode(_mode);
    for (final val in sessions.values) {
      if (val is Map && val['drawPool'] is List && (val['drawPool'] as List).isNotEmpty) {
        return true;
      }
    }

    if (_mode.isTeamMode) {
      final allRosters = SchoolSportsStore.exportAll();
      for (final cat in _activeCategories) {
        final key = _mode.storeKey(cat);
        final catMap = allRosters[key];
        if (catMap is Map) {
          for (final item in catMap.values) {
            if (item is Map) {
              final schoolName = (item['schoolName'] ?? '').toString().trim();
              final players = item['players'];
              final hasRosterPlayer = players is List &&
                  players.any((e) => e.toString().trim().isNotEmpty);
              if (schoolName.isNotEmpty || hasRosterPlayer) {
                return true;
              }
            }
          }
        }
      }
    }

    return false;
  }

  Future<void> _writeAutoBackupNow() async {
    try {
      if (!_hasMeaningfulDataForCurrentMode()) return;
      final payload = await _buildFullBackupPayload();
      await _storage.saveAutoBackupSnapshot(
        modeName: _mode.name,
        payload: payload,
      );
    } catch (_) {}
  }

  Future<void> _saveReferees() async {
    final snapshot = _current.hakemler
        .map((h) => RefereeEntry.fromJson(h.toJson()))
        .toList();
    for (final t in [..._all.values, ..._schoolAll.values, ..._analigAll.values]) {
      if (identical(t, _current)) continue;
      t.hakemler
        ..clear()
        ..addAll(snapshot.map((h) => RefereeEntry.fromJson(h.toJson())));
    }
    setState(() {});
    await _storage.saveAll(_all);
    await _storage.saveAll(_schoolAll);
    await _storage.saveAll(_analigAll, filePrefix: 'analig_');
    await _writeAutoBackupNow();
  }

  Future<void> _saveCurrent() async {
    setState(() {});
    await _storage.saveCategory(_current, filePrefix: _mode.filePrefix);
    await _storage.saveDrawSessions(PlayersTab.exportAllSessions());
    if (_mode.isTeamMode) {
      await _storage.saveSchoolRosters();
      await _storage.saveSchoolTeamMatches();
    }
    await _writeAutoBackupNow();
  }

  Future<void> _updateSharedInfo(Map<String, String> shared) async {
    final targetMap = _activeMap;
    for (final t in targetMap.values) {
      shared.forEach((k, v) => t.info[k] = v);
    }
    setState(() {});
    await _storage.saveAll(targetMap, filePrefix: _mode.filePrefix);
    await _writeAutoBackupNow();
  }

  Future<void> _exportFullBackup() async {
    try {
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';

      final activeMap = _activeMap;
      await _storage.saveAll(activeMap, filePrefix: _mode.filePrefix);
      await _storage.saveDrawSessions(PlayersTab.exportAllSessions());
      if (_mode.isTeamMode) {
        await _storage.saveSchoolRosters();
        await _storage.saveSchoolTeamMatches();
      }

      final payload = await _buildFullBackupPayload();
      final jsonStr = const JsonEncoder.withIndent('  ').convert(payload);

      if (!mounted) return;
      await CrossPlatformFileExporter.exportTextFile(
        context: context,
        dialogTitle: 'Tüm Ayarları Kaydet (Tam Yedek)',
        fileName: 'BadmintonMasaHakemi_Yedek_$stamp.json',
        extension: 'json',
        content: jsonStr,
        successPrefix: 'Tam yedek hazırlandı',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Yedek dosyası oluşturulamadı: $e')),
        );
      }
    }
  }

  Future<void> _importJson() async {
    final res = await FilePicker.platform.pickFiles(
      dialogTitle: 'Yedek veya JSON Kaydı Seç',
      type: FileType.any,
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    try {
      final picked = res.files.single;
      final String raw;
      if (picked.path != null && picked.path!.isNotEmpty) {
        raw = await File(picked.path!).readAsString();
      } else if (picked.bytes != null) {
        raw = utf8.decode(picked.bytes!);
      } else {
        return;
      }
      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      if (decoded['format'] == 'badminton_masa_hakemi_full_backup_v2' &&
          decoded['categories'] is Map) {
        final catsMap = decoded['categories'] as Map;
        final isAnaligBackup =
            decoded['mode'] == TournamentMode.anadoluYildizlarLigi.name;
        final isSchoolBackup = !isAnaligBackup &&
            (decoded['mode'] == TournamentMode.okulSporlari.name ||
                catsMap.keys.any((k) => kSchoolSportsCategories.contains(k.toString())));
        final isTeamBackup = isAnaligBackup || isSchoolBackup;
        final targetMap = isAnaligBackup
            ? _analigAll
            : (isSchoolBackup ? _schoolAll : _all);
        final targetCats = isTeamBackup ? kSchoolSportsCategories : kCategories;
        final targetPrefix = isAnaligBackup ? 'analig_' : '';

        for (final cat in targetCats) {
          if (catsMap[cat] is Map<String, dynamic>) {
            targetMap[cat] = Tournament.fromJson(
              catsMap[cat] as Map<String, dynamic>,
              fallbackCategory: cat,
            );
          } else if (catsMap[cat] is Map) {
            targetMap[cat] = Tournament.fromJson(
              Map<String, dynamic>.from(catsMap[cat] as Map),
              fallbackCategory: cat,
            );
          }
        }
        await _storage.saveAll(targetMap, filePrefix: targetPrefix);

        if (isTeamBackup && decoded['schoolRosters'] is Map) {
          SchoolSportsStore.importAll(
            Map<String, dynamic>.from(decoded['schoolRosters'] as Map),
          );
          await _storage.saveSchoolRosters();
        }
        if (isTeamBackup && decoded['schoolTeamMatches'] is Map) {
          TeamMatchStore.importAll(
            Map<String, dynamic>.from(decoded['schoolTeamMatches'] as Map),
          );
          await _storage.saveSchoolTeamMatches();
        }

        final targetMode = isAnaligBackup
            ? TournamentMode.anadoluYildizlarLigi
            : (isSchoolBackup
                ? TournamentMode.okulSporlari
                : TournamentMode.ilBirinciligi);

        if (decoded['drawSessions'] is Map) {
          PlayersTab.importSessionsForMode(
            targetMode,
            Map<String, dynamic>.from(decoded['drawSessions'] as Map),
          );
          await _storage.saveDrawSessions(PlayersTab.exportAllSessions());
        } else {
          PlayersTab.clearSessionsForMode(targetMode);
          await _storage.saveDrawSessions(PlayersTab.exportAllSessions());
        }

        if (decoded['pools'] is Map) {
          final poolsMap = decoded['pools'] as Map;
          for (final cat in targetCats) {
            final rawPool = poolsMap[cat];
            if (rawPool is List) {
              final list = rawPool
                  .whereType<Map>()
                  .map((e) => PoolPlayer.fromJson(Map<String, dynamic>.from(e)))
                  .where((p) => p.ad.trim().isNotEmpty)
                  .toList();
              await _poolService.save(cat, list);
            }
          }
        }

        final savedCat = decoded['currentCategory']?.toString();
        setState(() {
          _mode = targetMode;
          if (savedCat != null && targetCats.contains(savedCat)) {
            _currentCat = savedCat;
          } else if (!targetCats.contains(_currentCat)) {
            _currentCat = targetCats.first;
          }
          _dataVersion++;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tam yedek dosyası (tüm kategoriler, hakemler ve havuzlar) başarıyla geri yüklendi!'),
            ),
          );
        }
        return;
      }

      final imported = Tournament.fromJson(decoded, fallbackCategory: _currentCat);
      _activeMap[_currentCat] = imported;
      await _saveCurrent();
      setState(() => _dataVersion++);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('JSON turnuva kaydı başarıyla içe aktarıldı!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Dosya okunamadı: $e')));
      }
    }
  }

  Future<void> _confirmAndResetAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 40),
        title: const Text('Turnuva Bilgilerini Sıfırla'),
        content: const Text(
          'Programdaki aşağıdaki veriler kalıcı olarak silinecektir:\n\n'
          '• Turnuva künyesi (ad, tarih, salon, başhakem)\n'
          '• Tüm kategorilerdeki sporcular ve kuralar\n'
          '• Tüm maç skorları ve eleme sonuçları\n'
          '• Tüm sporcu havuzları\n\n'
          'Not: Kayıtlı hakem bilgileri KORUNUR (hakemleri yalnızca Hakemler sayfasından sıfırlayabilirsiniz).\n\n'
          'Devam etmek istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_forever),
            label: const Text('Evet, Sıfırla'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final targetMap = _activeMap;
    final targetCats = _activeCategories;
    final isTeam = _mode.isTeamMode;
    for (final cat in targetCats) {
      final savedReferees = targetMap[cat]?.hakemler ?? [];
      final fresh = Tournament(
        category: cat,
        nGroups: isTeam ? 1 : 8,
        groupSize: 4,
        sharedThirds: true,
      );
      if (_mode.defaultTournamentName.isNotEmpty) {
        fresh.info['ad'] = _mode.defaultTournamentName;
      }
      if (isTeam) {
        fresh.info['okul_set_sayisi'] = _mode.defaultSetPoints;
      }
      fresh.hakemler
        ..clear()
        ..addAll(savedReferees);
      targetMap[cat] = fresh;
      await _poolService.save(cat, []);
    }
    if (isTeam) {
      final modeStoreKeys = targetCats.map((c) => _mode.storeKey(c));
      SchoolSportsStore.clearCategories(modeStoreKeys);
      TeamMatchStore.clearCategories(modeStoreKeys);
      await _storage.saveSchoolRosters();
      await _storage.saveSchoolTeamMatches();
    }
    PlayersTab.clearSessionsForMode(_mode);
    await _storage.saveDrawSessions(PlayersTab.exportAllSessions());
    await _storage.saveAll(targetMap, filePrefix: _mode.filePrefix);

    setState(() => _dataVersion++);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Turnuva bilgileri, maçlar ve havuzlar sıfırlandı (Hakem bilgileri korundu).'),
        ),
      );
    }
  }

  Future<void> _confirmAndResetReferees() async {
    final count = _current.hakemler.length;
    if (count == 0) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.person_remove_alt_1_rounded, color: Colors.redAccent, size: 38),
        title: const Text('Tüm Hakemleri Sıfırla'),
        content: Text(
          'Hakemler sayfasındaki kayıtlı $count hakem tüm modlardan (İl Birinciliği, Okul Sporları, Anadolu Yıldızlar Ligi) kalıcı olarak silinecektir.\n\n'
          'Devam etmek istediğinizden emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_forever_rounded, size: 18),
            label: const Text('Evet, Hakemleri Sıfırla'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    for (final t in [..._all.values, ..._schoolAll.values, ..._analigAll.values]) {
      t.hakemler.clear();
    }
    await _storage.saveAll(_all);
    await _storage.saveAll(_schoolAll);
    await _storage.saveAll(_analigAll, filePrefix: 'analig_');

    setState(() => _dataVersion++);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$count kayıtlı hakem tüm modlardan sıfırlandı.')),
      );
    }
  }

  void _showAboutDialog() {
    final scheme = Theme.of(context).colorScheme;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black12),
              ),
              child: Image.asset(
                'assets/images/tbf_logo.png',
                height: 36,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.emoji_events_rounded,
                  size: 30,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Badminton Masa Hakemi',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  Text(
                    'Sürüm 2.0 • Turnuva Yönetim Sistemi',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'GELİŞTİRİCİ',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Dinçer GERÇELER',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.email_outlined, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                const SelectableText(
                  'dincergerceler@gmail.com',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.phone_outlined, size: 18, color: scheme.primary),
                const SizedBox(width: 8),
                const SelectableText(
                  '0545 210 0 210',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '© 2026 Dinçer GERÇELER. Tüm hakları saklıdır.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  void _openThemePickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Renk Teması Seç (6 Arayüz)',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
              const SizedBox(height: 10),
              for (final p in AppTheme.presets)
                ListTile(
                  leading: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [p.previewColor, p.accentColor]),
                      border: Border.all(color: Colors.black26),
                    ),
                  ),
                  title: Text(
                    p.name,
                    style: TextStyle(
                      fontWeight: p.id == widget.currentThemeId ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(p.subtitle),
                  trailing: p.id == widget.currentThemeId
                      ? Icon(Icons.check_circle, color: p.previewColor)
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    widget.onSelectTheme(p.id);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF062C30),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF26E2B3))),
      );
    }
    if (_showModeIntro) {
      return SplashIntroScreen(
        key: ValueKey('mode_intro_$_modeIntroSeq'),
        showSchoolLogo: _modeIntroIsSchool,
        showAnaligMode: _modeIntroIsAnalig,
        duration: const Duration(milliseconds: 3000),
        onFinished: () {
          if (mounted) setState(() => _showModeIntro = false);
        },
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 840;
    final isMobileCompact = screenWidth < 600;

    final pages = [
      InfoTab(
        key: ValueKey('info_${_mode.name}_${_currentCat}_$_dataVersion'),
        tournament: _current,
        allTournaments: _activeMap,
        onChanged: _saveCurrent,
        onSharedInfoChanged: _updateSharedInfo,
        onOpenAllResults: () => PdfService.previewAllResults(context, _activeMap),
        onExportBackup: _exportFullBackup,
        onImportBackup: _importJson,
        onResetAll: _confirmAndResetAll,
        mode: _mode,
      ),
      PlayersTab(
        key: ValueKey('players_${_mode.name}_${_currentCat}_$_dataVersion'),
        tournament: _current,
        onChanged: _saveCurrent,
        mode: _mode,
      ),
      MatchesTab(
        key: ValueKey('matches_${_mode.name}_${_currentCat}_$_dataVersion'),
        tournament: _current,
        onChanged: _saveCurrent,
        mode: _mode,
      ),
      StandingsTab(
        key: ValueKey('standings_${_mode.name}_${_currentCat}_$_dataVersion'),
        tournament: _current,
      ),
      Column(
        children: [
          if (_current.hakemler.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.badge_outlined,
                            size: 20,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Kayıtlı Hakem: ${_current.hakemler.length}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(color: Colors.redAccent.withOpacity(0.55)),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: _confirmAndResetReferees,
                        icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                        label: const Text('Tüm Hakemleri Sıfırla'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: RefereesTab(
              key: ValueKey('referees_${_mode.name}_${_currentCat}_$_dataVersion'),
              tournament: _current,
              onChanged: _saveReferees,
            ),
          ),
        ],
      ),
    ];

    final navLabels = [
      'Turnuva',
      _mode.isTeamMode ? 'Takımlar' : 'Sporcular',
      'Maçlar',
      'Puan / Eleme',
      'Hakemler',
    ];

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape &&
            _isFullscreen) {
          final next = toggleAppFullscreenMode();
          setState(() => _isFullscreen = next);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Builder(
        builder: (shellCtx) {
          final activeUiSpec = AppUiTemplates.byId(widget.currentUiTemplateId);
          final bool lightHdr = activeUiSpec.lightHeaderText;
          return Scaffold(
            appBar: AppBar(
              backgroundColor: activeUiSpec.id == 'classic' ? null : Colors.transparent,
              flexibleSpace: UiTemplateAppBarBackground(spec: activeUiSpec),
              iconTheme: lightHdr ? const IconThemeData(color: Colors.white) : null,
              toolbarHeight: isMobileCompact ? 56 : (screenWidth < 760 ? 58 : 68),
              titleSpacing: isMobileCompact ? 10 : 16,
              title: Builder(
                builder: (ctx) {
                  final w = MediaQuery.of(ctx).size.width;
                  final veryCompact = w < 680;
                  final compact = w < 920;
                  final double logoH = veryCompact ? 26 : (compact ? 34 : 42);
                  final arr = activeUiSpec.logoArrangement;

                  Widget buildGsbBox() {
                    if (arr == HeaderLogoArrangement.circularBadges) {
                      return Container(
                        width: logoH + 8,
                        height: logoH + 8,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: activeUiSpec.accentColor, width: 1.6),
                        ),
                        child: ClipOval(
                          child: Image.memory(
                            kGsbLogoBytes,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                      );
                    }
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(activeUiSpec.cardRadius * 0.6),
                        border: Border.all(
                          color: activeUiSpec.id == 'classic'
                              ? const Color(0xFFE31E24).withOpacity(0.25)
                              : activeUiSpec.accentColor.withOpacity(0.75),
                        ),
                      ),
                      child: Image.memory(
                        kGsbLogoBytes,
                        height: logoH,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    );
                  }

                  Widget buildTbfBox() {
                    if (arr == HeaderLogoArrangement.circularBadges) {
                      return Container(
                        width: logoH + 8,
                        height: logoH + 8,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: activeUiSpec.primaryColor, width: 1.6),
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/tbf_logo.png',
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                      );
                    }
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(activeUiSpec.cardRadius * 0.6),
                        border: Border.all(
                          color: activeUiSpec.id == 'classic'
                              ? Colors.black12
                              : activeUiSpec.primaryColor.withOpacity(0.65),
                        ),
                      ),
                      child: Image.asset(
                        'assets/images/tbf_logo.png',
                        height: logoH,
                        fit: BoxFit.contain,
                      ),
                    );
                  }

                  Widget buildLogoCluster() {
                    if (arr == HeaderLogoArrangement.pillShowcase) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.95),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: activeUiSpec.accentColor, width: 1.5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!veryCompact) ...[
                              Image.memory(kGsbLogoBytes, height: logoH * 0.86, fit: BoxFit.contain),
                              Container(
                                width: 1.2,
                                height: logoH * 0.65,
                                margin: const EdgeInsets.symmetric(horizontal: 8),
                                color: Colors.black12,
                              ),
                            ],
                            Image.asset('assets/images/tbf_logo.png', height: logoH * 0.86, fit: BoxFit.contain),
                          ],
                        ),
                      );
                    }
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!veryCompact) ...[
                          buildGsbBox(),
                          const SizedBox(width: 6),
                        ],
                        buildTbfBox(),
                      ],
                    );
                  }

                  Widget buildTitleBlock() {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isMobileCompact ? 'Masa Hakemi' : 'Badminton Masa Hakemi',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: activeUiSpec.fontFamily,
                            fontWeight: FontWeight.w900,
                            letterSpacing: activeUiSpec.id == 'classic' ? 0 : 0.3,
                            color: lightHdr ? Colors.white : null,
                            fontSize: isMobileCompact ? 13 : (veryCompact ? 13.5 : (compact ? 15 : 18)),
                          ),
                        ),
                        Text(
                          '${_current.category} • ${_current.nGroups}x${_current.groupSize}',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontFamily: activeUiSpec.fontFamily,
                                fontSize: isMobileCompact ? 10.5 : 12,
                                color: lightHdr ? Colors.white70 : null,
                              ),
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      buildLogoCluster(),
                      const SizedBox(width: 8),
                      Expanded(child: buildTitleBlock()),
                    ],
                  );
                },
              ),
              actions: [
                if (screenWidth >= 780)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Center(
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFF8F00).withOpacity(0.5),
                          ),
                        ),
                        child: _mode == TournamentMode.ilBirinciligi
                            ? Image.asset(
                                'assets/images/tbf_logo.png',
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                              )
                            : Image.memory(
                                _mode == TournamentMode.anadoluYildizlarLigi
                                    ? kAnaligLogoBytes
                                    : kOkulSporlariLogoBytes,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                              ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Center(
                    child: isMobileCompact
                        ? PopupMenuButton<TournamentMode>(
                            tooltip: 'Turnuva Modu (${_mode.chipLabel})',
                            initialValue: _mode,
                            onSelected: _onModeChanged,
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: TournamentMode.ilBirinciligi,
                                child: Text('İl Birinciliği Modu'),
                              ),
                              PopupMenuItem(
                                value: TournamentMode.okulSporlari,
                                child: Text('Okul Sporları Modu'),
                              ),
                              PopupMenuItem(
                                value: TournamentMode.anadoluYildizlarLigi,
                                child: Text('Anadolu Yıldızlar Ligi Modu'),
                              ),
                            ],
                            child: Container(
                              height: 34,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: lightHdr
                                    ? Colors.white.withOpacity(0.18)
                                    : const Color(0xFFFF8F00).withOpacity(0.16),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: lightHdr
                                      ? Colors.white54
                                      : const Color(0xFFFF8F00).withOpacity(0.6),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.emoji_events_rounded,
                                    size: 16,
                                    color: lightHdr ? Colors.white : const Color(0xFFE65100),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _mode == TournamentMode.ilBirinciligi
                                        ? 'İL'
                                        : (_mode == TournamentMode.okulSporlari ? 'OKUL' : 'ANALİG'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: lightHdr ? Colors.white : Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: lightHdr ? Colors.white : const Color(0xFFE65100),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : TournamentModeSwitchChip(
                            mode: _mode,
                            onModeChanged: _onModeChanged,
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Center(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                      clipBehavior: Clip.antiAlias,
                      child: PopupMenuButton<String>(
                        tooltip: 'Kategori Değiştir',
                        initialValue: _currentCat,
                        position: PopupMenuPosition.under,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant.withOpacity(0.6),
                          ),
                        ),
                        onSelected: (v) {
                          final prev = _current;
                          setState(() => _currentCat = v);
                          _storage.saveCategory(prev, filePrefix: _mode.filePrefix);
                        },
                        itemBuilder: (ctx) => [
                          for (final c in _activeCategories)
                            PopupMenuItem<String>(
                              value: c,
                              child: Row(
                                children: [
                                  Icon(
                                    c == _currentCat
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    size: 18,
                                    color: c == _currentCat
                                        ? Theme.of(ctx).colorScheme.primary
                                        : Theme.of(ctx).colorScheme.onSurfaceVariant.withOpacity(0.6),
                                  ),
                                  const SizedBox(width: 8),
                                  AnimatedCategoryIcon(category: c, size: 22),
                                  const SizedBox(width: 8),
                                  Text(
                                    c,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: c == _currentCat ? FontWeight.bold : FontWeight.w500,
                                      color: c == _currentCat
                                          ? Theme.of(ctx).colorScheme.primary
                                          : Theme.of(ctx).colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        child: Container(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: lightHdr
                                ? Colors.white.withOpacity(0.18)
                                : Theme.of(context).colorScheme.primaryContainer.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(activeUiSpec.cardRadius),
                            border: Border.all(
                              color: lightHdr
                                  ? Colors.white.withOpacity(0.55)
                                  : Theme.of(context).colorScheme.primary.withOpacity(0.45),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedCategoryIcon(category: _currentCat, size: 19),
                              if (screenWidth >= 560) ...[
                                const SizedBox(width: 6),
                                Text(
                                  _currentCat,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: activeUiSpec.fontFamily,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.2,
                                    color: lightHdr ? Colors.white : Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 17,
                                color: lightHdr ? Colors.white : Theme.of(context).colorScheme.primary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (screenWidth < 620)
                  PopupMenuButton<String>(
                    tooltip: 'Görünüm ve Ayarlar',
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: lightHdr ? Colors.white : Theme.of(context).colorScheme.primary,
                    ),
                    onSelected: (choice) {
                      if (choice == 'templates') {
                        showUiTemplatePickerDialog(
                          context,
                          currentTemplateId: widget.currentUiTemplateId,
                          onSelect: widget.onSelectUiTemplate,
                        );
                      } else if (choice == 'themes') {
                        _openThemePickerSheet();
                      } else if (choice == 'about') {
                        _showAboutDialog();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'templates',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.dashboard_customize_rounded),
                          title: Text('Arayüz Modu Seç (30 Şablon)'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'themes',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.palette_outlined),
                          title: Text('Renk Teması Seç (6 Tema)'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'about',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.verified_rounded),
                          title: Text('Geliştirici Hakkında'),
                        ),
                      ),
                    ],
                  )
                else ...[
                  Tooltip(
                    message: 'Arayüz Modu Seç (30 Tam Kapsamlı Şablon)',
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        icon: Icon(
                          Icons.dashboard_customize_rounded,
                          size: 21,
                          color: lightHdr ? Colors.white : Theme.of(context).colorScheme.primary,
                        ),
                        onPressed: () => showUiTemplatePickerDialog(
                          context,
                          currentTemplateId: widget.currentUiTemplateId,
                          onSelect: widget.onSelectUiTemplate,
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: PopupMenuButton<String>(
                      tooltip: 'Tema Seç (6 Arayüz)',
                      icon: const Icon(Icons.palette_outlined, size: 20),
                      initialValue: widget.currentThemeId,
                      onSelected: widget.onSelectTheme,
                      itemBuilder: (ctx) => [
                        for (final p in AppTheme.presets)
                          PopupMenuItem<String>(
                            value: p.id,
                            child: Row(
                              children: [
                                Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [p.previewColor, p.accentColor],
                                    ),
                                    border: Border.all(color: Colors.black26),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        p.name,
                                        style: TextStyle(
                                          fontWeight: p.id == widget.currentThemeId
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        p.subtitle,
                                        style: Theme.of(ctx).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                if (p.id == widget.currentThemeId)
                                  Icon(Icons.check, size: 18, color: p.previewColor),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (Platform.isWindows) ...[
                    const SizedBox(width: 4),
                    Tooltip(
                      message: _isFullscreen ? 'Pencere Moduna Geç' : 'Tam Ekran Yap',
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            final next = toggleAppFullscreenMode();
                            setState(() => _isFullscreen = next);
                          },
                          child: Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: (lightHdr ? Colors.white : Theme.of(context).colorScheme.primary)
                                    .withOpacity(0.45),
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              _isFullscreen
                                  ? Icons.fullscreen_exit_rounded
                                  : Icons.fullscreen_rounded,
                              size: 19,
                              color: lightHdr ? Colors.white : Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Tooltip(
                      message: 'Uygulamayı Kapat',
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => exit(0),
                          child: Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.red.withOpacity(0.35),
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 19,
                              color: Colors.red.shade600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ],
            ),
            body: SafeArea(
              child: UiTemplateBodyShell(
                spec: AppUiTemplates.byId(widget.currentUiTemplateId),
                isWide: isWide,
                navIndex: _navIndex,
                navLabels: navLabels,
                onSelectNav: (i) => setState(() => _navIndex = i),
                content: pages[_navIndex],
                developerBadge: _DeveloperSignatureBadge(
                  onTap: _showAboutDialog,
                ),
              ),
            ),
            bottomNavigationBar: isWide
                ? null
                : NavigationBar(
                    height: 68,
                    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                    selectedIndex: _navIndex,
                    onDestinationSelected: (i) => setState(() => _navIndex = i),
                    destinations: [
                      for (int i = 0; i < navLabels.length; i++)
                        NavigationDestination(
                          icon: RealisticNavIcon(
                            index: i,
                            selected: false,
                            size: 24,
                          ),
                          selectedIcon: RealisticNavIcon(
                            index: i,
                            selected: true,
                            size: 24,
                          ),
                          label: navLabels[i],
                          tooltip: navLabels[i],
                        ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _DeveloperSignatureBadge extends StatefulWidget {
  final VoidCallback onTap;

  const _DeveloperSignatureBadge({required this.onTap});

  @override
  State<_DeveloperSignatureBadge> createState() => _DeveloperSignatureBadgeState();
}

class _DeveloperSignatureBadgeState extends State<_DeveloperSignatureBadge>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;
  late final AnimationController _orbitCtrl;

  @override
  void initState() {
    super.initState();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedSlide(
        offset: _hovered ? const Offset(0, -0.04) : Offset.zero,
        duration: const Duration(milliseconds: 210),
        curve: Curves.easeOutCubic,
        child: AnimatedBuilder(
          animation: _orbitCtrl,
          builder: (ctx, child) {
            return CustomPaint(
              painter: _DeveloperBadgeOrbitPainter(
                phase: _orbitCtrl.value,
                hovered: _hovered,
                primary: cs.primary,
                secondary: cs.secondary,
                isDark: isDark,
              ),
              child: child,
            );
          },
          child: Material(
            color: _hovered
                ? (isDark
                    ? const Color(0xFF1A162E).withOpacity(0.96)
                    : Colors.white)
                : (isDark
                    ? cs.surfaceContainerHighest.withOpacity(0.55)
                    : cs.surfaceContainerHighest.withOpacity(0.35)),
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              splashColor: cs.primary.withOpacity(0.18),
              highlightColor: cs.primary.withOpacity(0.08),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      transform: Matrix4.identity()
                        ..rotateZ(_hovered ? 0.14 : 0.0),
                      transformAlignment: Alignment.center,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            cs.primary.withOpacity(_hovered ? 0.28 : 0.14),
                            cs.secondary.withOpacity(_hovered ? 0.22 : 0.08),
                          ],
                        ),
                      ),
                      child: Icon(
                        Icons.verified_rounded,
                        size: 15,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'GELİŞTİRİCİ',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: _hovered
                            ? cs.primary
                            : cs.onSurfaceVariant.withOpacity(0.78),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Dinçer\nGERÇELER',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        height: 1.18,
                        color: _hovered ? cs.primary : cs.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeveloperBadgeOrbitPainter extends CustomPainter {
  final double phase;
  final bool hovered;
  final Color primary;
  final Color secondary;
  final bool isDark;

  _DeveloperBadgeOrbitPainter({
    required this.phase,
    required this.hovered,
    required this.primary,
    required this.secondary,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(18));

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = primary.withOpacity(hovered ? 0.35 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final sweep = SweepGradient(
      colors: [
        Colors.transparent,
        primary.withOpacity(hovered ? 0.35 : 0.12),
        secondary.withOpacity(hovered ? 0.90 : 0.45),
        primary.withOpacity(hovered ? 1.0 : 0.65),
        Colors.transparent,
      ],
      stops: const [0.0, 0.55, 0.78, 0.92, 1.0],
      transform: GradientRotation(phase * 2 * 3.141592653589793),
    );

    if (hovered) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = sweep.createShader(rect)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
      );
    }

    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = sweep.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = hovered ? 2.0 : 1.35,
    );
  }

  @override
  bool shouldRepaint(covariant _DeveloperBadgeOrbitPainter old) {
    return old.phase != phase ||
        old.hovered != hovered ||
        old.primary != primary ||
        old.secondary != secondary ||
        old.isDark != isDark;
  }
}
