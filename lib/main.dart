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
  int _navIndex = 2; // Varsayilan: Maclar
  int _dataVersion = 0; // Sifirlama / yedek yukleme sonrasi alt ekranlari yenilemek icin
  int _refSyncVersion = 0; // Hakem listesi sifirlama / yedek yukleme sonrasi yenilemek icin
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

  String _refereeDedupeKey(RefereeEntry h, int fallbackIdx) {
    final tcClean = h.tc.replaceAll(RegExp(r'\D+'), '').trim();
    final adUp = h.ad.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
    final telClean = h.tel.replaceAll(RegExp(r'\D+'), '').trim();
    final ibanClean = h.iban.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    // Ayni T.C. farkli kisilerde (or. CSV'de iki hakemde ayni TC) gorunurse isimle birlikte ayirt et
    if (tcClean.isNotEmpty && adUp.isNotEmpty) {
      return 'TC:$tcClean|AD:$adUp';
    }
    if (tcClean.isNotEmpty) {
      return 'TC:$tcClean|IDX:$fallbackIdx';
    }
    if (adUp.isNotEmpty && telClean.isNotEmpty) {
      return 'AD:$adUp|TEL:$telClean';
    }
    if (adUp.isNotEmpty && ibanClean.isNotEmpty) {
      return 'AD:$adUp|IBAN:$ibanClean';
    }
    if (adUp.isNotEmpty) {
      return 'AD:$adUp|IDX:$fallbackIdx';
    }
    return 'ROW:$fallbackIdx';
  }

  Future<void> _syncInitialReferees(
    Map<String, Tournament> ilMap,
    Map<String, Tournament> schoolMap,
    Map<String, Tournament> analigMap,
  ) async {
    final allTourneys = <Tournament>[
      ...ilMap.values,
      ...schoolMap.values,
      ...analigMap.values,
    ];

    // En fazla dolu hakem kaydina sahip turnuva listesini ana kaynak al (kismi kayip/eksik dosyayi ezmemek icin)
    Tournament? richestTourney;
    int maxValidRefs = -1;
    for (final t in allTourneys) {
      int validCount = 0;
      for (final h in t.hakemler) {
        final tcClean = h.tc.replaceAll(RegExp(r'\s+'), '');
        final adUp = h.ad.trim().toUpperCase();
        if (tcClean == '20122638240' || adUp == 'İUEİUE' || adUp == 'IUEIUE') continue;
        if (adUp.isNotEmpty || tcClean.isNotEmpty || h.tel.trim().isNotEmpty || h.iban.trim().isNotEmpty) {
          validCount++;
        }
      }
      if (validCount > maxValidRefs) {
        maxValidRefs = validCount;
        richestTourney = t;
      }
    }

    final merged = <RefereeEntry>[];
    final seen = <String>{};
    bool removedDummy = false;
    int idxCounter = 0;

    final orderedSources = <Tournament>[
      if (richestTourney != null) richestTourney,
      ...allTourneys,
    ];

    for (final t in orderedSources) {
      for (final h in t.hakemler) {
        final tcClean = h.tc.replaceAll(RegExp(r'\s+'), '');
        final adUp = h.ad.trim().toUpperCase();
        if (tcClean == '20122638240' || adUp == 'İUEİUE' || adUp == 'IUEIUE') {
          removedDummy = true;
          continue;
        }
        if (adUp.isEmpty && tcClean.isEmpty && h.tel.trim().isEmpty && h.iban.trim().isEmpty) {
          continue;
        }
        final key = _refereeDedupeKey(h, idxCounter++);
        if (seen.contains(key)) continue;
        seen.add(key);
        merged.add(RefereeEntry.fromJson(h.toJson()));
      }
    }

    for (final t in allTourneys) {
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

  /// Aktif modda gercek bir turnuva verisi (en az 1 sporcu/takim, havuz kaydi,
  /// mac skoru veya kadro) olup olmadigini kontrol eder.
  /// Bos ekranin bir onceki dolu otomatik yedegi ezmesini engeller.
  bool _hasMeaningfulDataForCurrentMode() {
    for (final t in _activeMap.values) {
      final hasPlayer = t.players.any(
        (p) => p.ad.trim().isNotEmpty && !t.isBay(p.kura),
      );
      if (hasPlayer || t.results.isNotEmpty || t.hakemler.isNotEmpty) {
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
    try {
      final snapshot = _current.hakemler
          .map((h) => RefereeEntry.fromJson(h.toJson()))
          .toList();
      for (final t in [..._all.values, ..._schoolAll.values, ..._analigAll.values]) {
        if (identical(t, _current)) continue;
        t.hakemler
          ..clear()
          ..addAll(snapshot.map((h) => RefereeEntry.fromJson(h.toJson())));
      }
      if (mounted) setState(() {});
      await _storage.saveAll(_all);
      await _storage.saveAll(_schoolAll);
      await _storage.saveAll(_analigAll, filePrefix: 'analig_');
      await _writeAutoBackupNow();
    } catch (_) {}
  }

  Future<void> _saveCurrent() async {
    try {
      if (mounted) setState(() {});
      await _storage.saveCategory(_current, filePrefix: _mode.filePrefix);
      await _storage.saveDrawSessions(PlayersTab.exportAllSessions());
      if (_mode.isTeamMode) {
        await _storage.saveSchoolRosters();
        await _storage.saveSchoolTeamMatches();
      }
      await _writeAutoBackupNow();
    } catch (_) {}
  }

  Future<void> _updateSharedInfo(Map<String, String> shared) async {
    try {
      final targetMap = _activeMap;
      for (final t in targetMap.values) {
        shared.forEach((k, v) => t.info[k] = v);
      }
      if (mounted) setState(() {});
      await _storage.saveAll(targetMap, filePrefix: _mode.filePrefix);
      await _writeAutoBackupNow();
    } catch (_) {}
  }

  /// Tum kategorileri, hakemleri, maclari, turnuva bilgilerini ve sporcu havuzlarini tek bir Save (.json) dosyasina aktarir.
  Future<void> _exportFullBackup() async {
    try {
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';

      final outputPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Tüm Ayarları Kaydet (Tam Yedek)',
        fileName: 'BadmintonMasaHakemi_Yedek_$stamp.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (outputPath == null) return;

      final finalPath = outputPath.toLowerCase().endsWith('.json')
          ? outputPath
          : '$outputPath.json';

      final activeMap = _activeMap;
      final activeCats = _activeCategories;

      // Once aktif moddaki tum degisiklikleri (gruplar, sporcular, havuzlar, kadrolar) diske de senkronize et
      await _storage.saveAll(activeMap, filePrefix: _mode.filePrefix);
      await _storage.saveDrawSessions(PlayersTab.exportAllSessions());
      if (_mode.isTeamMode) {
        await _storage.saveSchoolRosters();
        await _storage.saveSchoolTeamMatches();
      }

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

      final payload = <String, dynamic>{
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

      await File(finalPath).writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tüm ayarlar başarıyla kaydedildi: $finalPath')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Yedek dosyası oluşturulamadı: $e')),
        );
      }
    }
  }

  /// Hem Tam Yedek (.json) hem de tek kategori Python JSON kayitlarini ice aktarir.
  Future<void> _importJson() async {
    final res = await FilePicker.platform.pickFiles(
      dialogTitle: 'Yedek veya JSON Kaydı Seç',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (res == null || res.files.single.path == null) return;
    try {
      final raw = await File(res.files.single.path!).readAsString();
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

        // Yedekten yuklenen hakem listesini tum kategori ve modlara esitle
        final restoredRefs = <RefereeEntry>[];
        for (final cat in targetCats) {
          final tm = targetMap[cat];
          if (tm != null && tm.hakemler.isNotEmpty) {
            for (final h in tm.hakemler) {
              restoredRefs.add(RefereeEntry.fromJson(h.toJson()));
            }
            break;
          }
        }
        if (restoredRefs.isNotEmpty) {
          for (final t in [..._all.values, ..._schoolAll.values, ..._analigAll.values]) {
            t.hakemler
              ..clear()
              ..addAll(restoredRefs.map((h) => RefereeEntry.fromJson(h.toJson())));
          }
          await _storage.saveAll(_all);
          await _storage.saveAll(_schoolAll);
          await _storage.saveAll(_analigAll, filePrefix: 'analig_');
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
        await _writeAutoBackupNow();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tam yedek dosyası (tüm kategoriler, hakemler ve havuzlar) başarıyla geri yüklendi!'),
            ),
          );
        }
        return;
      }

      // Tek kategori / Python JSON kaydi
      final imported = Tournament.fromJson(decoded, fallbackCategory: _currentCat);
      _activeMap[_currentCat] = imported;
      await _saveCurrent();
      setState(() {
      _dataVersion++;
      _refSyncVersion++;
    });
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

  /// Onay alarak programdaki turnuva bilgilerini (hakemler HARIC) sifirlar.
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

  /// Hakemler sayfasindaki tum kayitli hakemleri onay alarak tum modlardan sifirlar.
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

    final isWide = MediaQuery.of(context).size.width >= 840;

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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        size: 20,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kayıtlı Hakem Sayısı: ${_current.hakemler.length}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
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
              key: ValueKey('referees_global_${_dataVersion}_$_refSyncVersion'),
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
          final bool isDarg = activeUiSpec.id != 'classic';
          final bool lightHdr = activeUiSpec.lightHeaderText || isDarg;
          return Scaffold(
      backgroundColor: isDarg ? activeUiSpec.canvasBg : null,
      appBar: AppBar(
        backgroundColor: isDarg ? Colors.transparent : null,
        flexibleSpace: isDarg ? UiTemplateAppBarBackground(spec: activeUiSpec) : null,
        iconTheme: lightHdr ? const IconThemeData(color: Colors.white) : null,
        toolbarHeight: MediaQuery.of(context).size.width < 760 ? 54 : 68,
        titleSpacing: MediaQuery.of(context).size.width < 680 ? 6 : 16,
        title: Builder(
          builder: (ctx) {
            final w = MediaQuery.of(ctx).size.width;
            final veryCompact = w < 680;
            final compact = w < 920;
            final double logoH = veryCompact ? 26 : (compact ? 36 : 44);
            return Row(
              children: [
                if (!veryCompact) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE31E24).withOpacity(0.25)),
                    ),
                    child: Image.memory(
                      kGsbLogoBytes,
                      height: logoH,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Image.asset(
                    'assets/images/tbf_logo.png',
                    height: logoH,
                    fit: BoxFit.contain,
                  ),
                ),
                if (w >= 520) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Badminton Masa Hakemi',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: lightHdr ? Colors.white : null,
                            fontSize: veryCompact ? 12.5 : (compact ? 15 : 18),
                          ),
                        ),
                        if (!veryCompact)
                          Text(
                            '${_current.category} • ${_current.nGroups}x${_current.groupSize}',
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: lightHdr ? Colors.white70 : null,
                                ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        actions: [
          if (MediaQuery.of(context).size.width >= 780)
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
          if (MediaQuery.of(context).size.width >= 440)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Center(
                child: TournamentModeSwitchChip(
                  mode: _mode,
                  onModeChanged: _onModeChanged,
                ),
              ),
            ),
          if (MediaQuery.of(context).size.width >= 360)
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
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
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
                          AnimatedCategoryIcon(category: _currentCat, size: 20),
                          if (MediaQuery.of(context).size.width >= 560) ...[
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
                            size: 18,
                            color: lightHdr ? Colors.white : Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (MediaQuery.of(context).size.width >= 500)
            Tooltip(
              message: 'Arayüz Modu Seç (Varsayılan / DARG)',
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
          if (MediaQuery.of(context).size.width >= 500)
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
          if (MediaQuery.of(context).size.width >= 620) ...[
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
                  hoverColor: Theme.of(context).colorScheme.primary.withOpacity(0.14),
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
                  hoverColor: Colors.red.withOpacity(0.14),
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
              height: MediaQuery.of(context).size.width < 460 ? 64 : 74,
              labelBehavior: MediaQuery.of(context).size.width < 460
                  ? NavigationDestinationLabelBehavior.alwaysHide
                  : NavigationDestinationLabelBehavior.alwaysShow,
              selectedIndex: _navIndex,
              onDestinationSelected: (i) => setState(() => _navIndex = i),
              destinations: [
                for (int i = 0; i < navLabels.length; i++)
                  NavigationDestination(
                    icon: RealisticNavIcon(
                      index: i,
                      selected: false,
                      size: MediaQuery.of(context).size.width < 460 ? 24 : 30,
                    ),
                    selectedIcon: RealisticNavIcon(
                      index: i,
                      selected: true,
                      size: MediaQuery.of(context).size.width < 460 ? 24 : 30,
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



class _CategoryModeIcon extends StatelessWidget {
  final String category;
  final double size;

  const _CategoryModeIcon({
    required this.category,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    final u = category.toUpperCase();
    final isMixed = u.contains('KARIŞIK') || (u.contains('KIZ') && u.contains('ERKEK'));
    final isFemale = !isMixed && u.contains('KIZ');
    final isMale = !isMixed && u.contains('ERKEK');
    final isDoubles = u.contains('ÇİFT') || isMixed;

    const maleColor = Color(0xFF1565C0);
    const maleAltColor = Color(0xFF1E88E5);
    const femaleColor = Color(0xFFD81B60);
    const femaleAltColor = Color(0xFFEC407A);

    if (isMixed) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.face_rounded, size: size * 0.92, color: maleColor),
          const SizedBox(width: 2),
          Icon(Icons.face_3_rounded, size: size * 0.92, color: femaleColor),
        ],
      );
    }

    if (isFemale) {
      if (isDoubles) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.face_3_rounded, size: size * 0.92, color: femaleColor),
            const SizedBox(width: 2),
            Icon(Icons.face_3_rounded, size: size * 0.92, color: femaleAltColor),
          ],
        );
      }
      return Icon(Icons.face_3_rounded, size: size, color: femaleColor);
    }

    if (isMale) {
      if (isDoubles) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.face_rounded, size: size * 0.92, color: maleColor),
            const SizedBox(width: 2),
            Icon(Icons.face_rounded, size: size * 0.92, color: maleAltColor),
          ],
        );
      }
      return Icon(Icons.face_rounded, size: size, color: maleColor);
    }

    return const _BadmintonBadgeIcon(size: 22);
  }
}

class _BadmintonBadgeIcon extends StatelessWidget {
  final double size;

  const _BadmintonBadgeIcon({this.size = 22});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BadmintonBadgePainter(),
      ),
    );
  }
}

class _BadmintonBadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Renkli Badminton Raketi (sol-ustten sag-alta egimli)
    canvas.save();
    canvas.translate(w * 0.44, h * 0.48);
    canvas.rotate(-0.62);

    // Raket kafasi (kirmizi-turuncu gradyan cerceve + acik kordaj)
    final headRect = Rect.fromCenter(
      center: Offset(0, -h * 0.16),
      width: w * 0.40,
      height: h * 0.48,
    );

    final headFill = Paint()
      ..color = const Color(0xFFFFFFFF).withOpacity(0.85)
      ..style = PaintingStyle.fill;
    canvas.drawOval(headRect, headFill);

    // Kordaj cizgileri
    final stringPaint = Paint()
      ..color = const Color(0xFF90A4AE)
      ..strokeWidth = 0.65;
    canvas.save();
    canvas.clipPath(Path()..addOval(headRect));
    for (double dx = -0.14; dx <= 0.14; dx += 0.07) {
      canvas.drawLine(
        Offset(w * dx, headRect.top),
        Offset(w * dx, headRect.bottom),
        stringPaint,
      );
    }
    for (double dy = -0.34; dy <= 0.04; dy += 0.09) {
      canvas.drawLine(
        Offset(headRect.left, h * dy),
        Offset(headRect.right, h * dy),
        stringPaint,
      );
    }
    canvas.restore();

    final framePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE53935), Color(0xFFFF7043)],
      ).createShader(headRect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawOval(headRect, framePaint);

    // Bogaz (T-joint) ve saft
    final shaftPaint = Paint()
      ..color = const Color(0xFF1565C0)
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, headRect.bottom), Offset(0, h * 0.24), shaftPaint);

    // Tutma sapi (grip - sari/altin)
    final gripPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, h * 0.24), Offset(0, h * 0.42), gripPaint);

    canvas.restore();

    // 2. Renkli Badminton Tuy Topu (Shuttlecock - sag alt kose)
    canvas.save();
    canvas.translate(w * 0.72, h * 0.66);
    canvas.rotate(0.45);

    // Tuy etegi (beyaz + acik mavi kenar)
    final featherPath = Path()
      ..moveTo(-w * 0.15, -h * 0.16)
      ..lineTo(w * 0.15, -h * 0.16)
      ..lineTo(w * 0.08, h * 0.04)
      ..lineTo(-w * 0.08, h * 0.04)
      ..close();

    canvas.drawPath(
      featherPath,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      featherPath,
      Paint()
        ..color = const Color(0xFF0288D1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Tuy cizgileri
    final featherLine = Paint()
      ..color = const Color(0xFF4FC3F7)
      ..strokeWidth = 0.7;
    canvas.drawLine(Offset(0, -h * 0.16), Offset(0, h * 0.04), featherLine);
    canvas.drawLine(Offset(-w * 0.07, -h * 0.16), Offset(-w * 0.04, h * 0.04), featherLine);
    canvas.drawLine(Offset(w * 0.07, -h * 0.16), Offset(w * 0.04, h * 0.04), featherLine);

    // Mantar baslik (canli yesil / kirmizi seritli)
    final corkRect = Rect.fromCenter(
      center: Offset(0, h * 0.08),
      width: w * 0.16,
      height: h * 0.12,
    );
    canvas.drawOval(
      corkRect,
      Paint()
        ..color = const Color(0xFF2E7D32)
        ..style = PaintingStyle.fill,
    );
    canvas.drawLine(
      Offset(-w * 0.08, h * 0.04),
      Offset(w * 0.08, h * 0.04),
      Paint()
        ..color = const Color(0xFFE53935)
        ..strokeWidth = 1.3,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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

    // Sabit ince dis cerceve
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = primary.withOpacity(hovered ? 0.35 : 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Cerceve etrafinda surekli donen yorunge isik halkasi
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
