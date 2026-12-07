import 'package:flutter/material.dart';
import '../../core/tr_upper_formatter.dart';
import '../../core/badminton_core.dart';
import '../../core/school_sports_mode.dart';
import '../../core/coach_print_service.dart';
import '../../core/regulation_bye_table.dart';
import '../animated_category_icons.dart';
import '../ui_template_shell.dart';

class PlayersTab extends StatefulWidget {
  final Tournament tournament;
  final VoidCallback onChanged;
  final TournamentMode mode;

  const PlayersTab({
    super.key,
    required this.tournament,
    required this.onChanged,
    this.mode = TournamentMode.ilBirinciligi,
  });

  /// Secili moda ait tum kategori havuzlarini (kura bekleyen sporcu/takimlar ve seri basi atamalari) disa aktarir.
  static Map<String, dynamic> exportSessionsForMode(TournamentMode mode) {
    final prefix = '${mode.name}::';
    final out = <String, dynamic>{};
    _PlayersTabState._sessionsByCategory.forEach((key, session) {
      if (key.startsWith(prefix)) {
        final cat = key.substring(prefix.length);
        out[cat] = session.toJson();
      }
    });
    return out;
  }

  /// Secili moda ait kategori havuzlarini yedekten geri yukler.
  static void importSessionsForMode(
    TournamentMode mode,
    Map<String, dynamic>? raw,
  ) {
    clearSessionsForMode(mode);
    if (raw == null) return;
    raw.forEach((cat, val) {
      if (val is Map) {
        final sessionKey = '${mode.name}::$cat';
        _PlayersTabState._sessionsByCategory[sessionKey] =
            _CategoryDrawSession.fromJson(Map<String, dynamic>.from(val));
      }
    });
  }

  /// Secili modun bellek ici havuz oturumlarini temizler.
  static void clearSessionsForMode(TournamentMode mode) {
    final prefix = '${mode.name}::';
    _PlayersTabState._sessionsByCategory
        .removeWhere((key, _) => key.startsWith(prefix));
  }

  /// Tum modlarin havuz oturumlarini otomatik disk kaydi icin disa aktarir.
  static Map<String, dynamic> exportAllSessions() {
    final out = <String, dynamic>{};
    _PlayersTabState._sessionsByCategory.forEach((key, session) {
      if (session.drawPool.isNotEmpty || session.savedSeedAssignments.isNotEmpty) {
        out[key] = session.toJson();
      }
    });
    return out;
  }

  /// Tum modlarin havuz oturumlarini disk kaydindan geri yukler.
  static void importAllSessions(Map<String, dynamic>? raw) {
    _PlayersTabState._sessionsByCategory.clear();
    if (raw == null) return;
    raw.forEach((key, val) {
      if (val is Map) {
        _PlayersTabState._sessionsByCategory[key] =
            _CategoryDrawSession.fromJson(Map<String, dynamic>.from(val));
      }
    });
  }

  @override
  State<PlayersTab> createState() => _PlayersTabState();
}

class _CategoryDrawSession {
  final List<Map<String, String>> drawPool = [];
  final Map<String, int> savedSeedAssignments = {};
  bool keepSeeds = true;
  bool avoidSameClub = true;
  bool useRegulationByes = true;
  bool showPoolPanel = false;

  Map<String, dynamic> toJson() => {
        'drawPool': drawPool.map((m) => Map<String, String>.from(m)).toList(),
        'savedSeedAssignments': Map<String, int>.from(savedSeedAssignments),
        'keepSeeds': keepSeeds,
        'avoidSameClub': avoidSameClub,
        'useRegulationByes': useRegulationByes,
      };

  static _CategoryDrawSession fromJson(Map<String, dynamic> j) {
    final s = _CategoryDrawSession();
    final rawPool = j['drawPool'];
    if (rawPool is List) {
      for (final item in rawPool) {
        if (item is Map) {
          final map = <String, String>{};
          item.forEach((k, v) => map[k.toString()] = (v ?? '').toString());
          if ((map['ad'] ?? '').trim().isNotEmpty) {
            s.drawPool.add(map);
          }
        }
      }
    }
    final rawSeeds = j['savedSeedAssignments'];
    if (rawSeeds is Map) {
      rawSeeds.forEach((k, v) {
        if (v is num) {
          s.savedSeedAssignments[k.toString()] = v.toInt();
        }
      });
    }
    if (j['keepSeeds'] is bool) s.keepSeeds = j['keepSeeds'] as bool;
    if (j['avoidSameClub'] is bool) s.avoidSameClub = j['avoidSameClub'] as bool;
    if (j['useRegulationByes'] is bool) {
      s.useRegulationByes = j['useRegulationByes'] as bool;
    }
    return s;
  }
}

class _PlayersTabState extends State<PlayersTab> {
  static final Map<String, _CategoryDrawSession> _sessionsByCategory = {};

  String get _sessionKey => '${widget.mode.name}::${widget.tournament.category}';

  _CategoryDrawSession get _session =>
      _sessionsByCategory.putIfAbsent(_sessionKey, () => _CategoryDrawSession());

  List<Map<String, String>> get _drawPool => _session.drawPool;
  Map<String, int> get _savedSeedAssignments => _session.savedSeedAssignments;
  bool get _keepSeeds => _session.keepSeeds;
  set _keepSeeds(bool v) => _session.keepSeeds = v;
  bool get _avoidSameClub => _session.avoidSameClub;
  set _avoidSameClub(bool v) => _session.avoidSameClub = v;
  bool get _useRegulationByes => _session.useRegulationByes;
  set _useRegulationByes(bool v) => _session.useRegulationByes = v;
  bool get _showPoolPanel => _session.showPoolPanel;
  set _showPoolPanel(bool v) => _session.showPoolPanel = v;

  /// Il modunda havuzdaki + gruplara yerlesmis tum sporculari tek listede dondurur.
  List<({String ad, String kulup, String antrenor, String? kura, bool inPool, int? poolIdx})>
      _allIlPlayers() {
    final t = widget.tournament;
    final items = <({
      String ad,
      String kulup,
      String antrenor,
      String? kura,
      bool inPool,
      int? poolIdx,
    })>[];

    for (final p in t.players) {
      final ad = p.ad.trim();
      if (ad.isEmpty || t.isBay(p.kura)) continue;
      items.add((
        ad: ad,
        kulup: p.kulup.trim(),
        antrenor: p.antrenor.trim(),
        kura: p.kura,
        inPool: false,
        poolIdx: null,
      ));
    }

    for (int i = 0; i < _drawPool.length; i++) {
      final item = _drawPool[i];
      final ad = (item['ad'] ?? '').trim();
      if (ad.isEmpty) continue;
      items.add((
        ad: ad,
        kulup: (item['kulup'] ?? '').trim(),
        antrenor: (item['antrenor'] ?? '').trim(),
        kura: null,
        inPool: true,
        poolIdx: i,
      ));
    }

    return items;
  }

  int _countPlacedEntries() {
    final t = widget.tournament;
    int count = 0;
    for (final p in t.players) {
      if (t.isBay(p.kura)) continue;
      if (_isSchoolMode) {
        final roster = SchoolSportsStore.rosterFor(
          category: _storeCat,
          teamCode: p.kura,
        );
        final schoolTitle = roster.schoolName.trim().isNotEmpty
            ? roster.schoolName.trim()
            : p.ad.trim();
        if (schoolTitle.isNotEmpty) count++;
      } else {
        if (p.ad.trim().isNotEmpty) count++;
      }
    }
    return count;
  }

  Future<void> _confirmRemovePoolItemAt(int poolIdx) async {
    if (poolIdx < 0 || poolIdx >= _drawPool.length) return;
    final item = _drawPool[poolIdx];
    final name = (item['ad'] ?? '').trim();
    final entityLabel = _isSchoolMode ? 'takımı' : 'sporcuyu';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(_isSchoolMode ? 'Takımı Havuzdan Sil' : 'Sporcuyu Havuzdan Sil'),
            ),
          ],
        ),
        content: Text(
          '"$name" adlı $entityLabel havuzdan silmek istediğinize emin misiniz?',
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
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Evet, Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _removePoolItemAt(poolIdx);
    }
  }

  void _removePoolItemAt(int poolIdx) {
    if (poolIdx < 0 || poolIdx >= _drawPool.length) return;
    final removed = _drawPool.removeAt(poolIdx);
    final key =
        '${(removed['ad'] ?? '').trim().toUpperCase()}||${(removed['kulup'] ?? '').trim().toUpperCase()}';
    // Baska ayni kayit yoksa seri basi isaretini temizle
    final stillExists = _drawPool.any(
      (e) =>
          '${(e['ad'] ?? '').trim().toUpperCase()}||${(e['kulup'] ?? '').trim().toUpperCase()}' ==
          key,
    ) ||
        widget.tournament.players.any(
          (p) =>
              '${p.ad.trim().toUpperCase()}||${p.kulup.trim().toUpperCase()}' == key,
        );
    if (!stillExists) {
      _savedSeedAssignments.remove(key);
    }
    widget.onChanged();
    setState(() {});
  }

  /// Tum modlarda (Il Birinciligi, Okul Sporlari, Anadolu Yildizlar Ligi)
  /// Sporcu / Takim Havuzunu temizlemek icin onay penceresi acar.
  Future<void> _confirmClearPool() async {
    final poolCount = _drawPool.length;
    final placedCount = _countPlacedEntries();
    if (poolCount == 0 && placedCount == 0) return;

    final entityLabel = _isSchoolMode ? 'takım' : 'sporcu';
    final poolTitle = _isSchoolMode ? 'Takım Havuzunu Temizle' : 'Sporcu Havuzunu Temizle';

    // Donus degeri: 'all' -> havuz + gruplar (tam temizlik), 'pool' -> sadece kura bekleyen havuz
    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.cleaning_services_rounded, color: Colors.redAccent),
            const SizedBox(width: 10),
            Expanded(child: Text(poolTitle)),
          ],
        ),
        content: Text(
          poolCount > 0 && placedCount > 0
              ? 'Havuzda kura bekleyen $poolCount $entityLabel ve gruplara yerleşmiş $placedCount $entityLabel bulunuyor.\n\n'
                '• Evet, Tümünü Temizle: Hem havuzdaki hem gruplardaki tüm kayıtlar (kadro ve maçlar dahil) eksiksiz silinir.\n'
                '• Sadece Kura Bekleyenleri Sil: Yalnızca kura bekleyen $poolCount $entityLabel silinir, gruplar korunur.'
              : (poolCount > 0
                  ? 'Havuzdaki $poolCount $entityLabel tamamen temizlenecek.\n\nDevam etmek istediğinize emin misiniz?'
                  : 'Havuz listesinde gruplara yerleşmiş $placedCount $entityLabel görünüyor.\n\n'
                    'Tümünü (havuz + gruplar + kadrolar) tamamen temizlemek istediğinize emin misiniz?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          if (poolCount > 0 && placedCount > 0)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.deepOrange,
                side: BorderSide(color: Colors.deepOrange.withOpacity(0.6)),
              ),
              onPressed: () => Navigator.pop(ctx, 'pool'),
              icon: const Icon(Icons.hourglass_disabled_rounded, size: 18),
              label: const Text('Sadece Kura Bekleyenleri Sil'),
            ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, placedCount > 0 ? 'all' : 'pool'),
            icon: const Icon(Icons.delete_sweep_outlined, size: 18),
            label: Text(
              placedCount > 0 ? 'Evet, Tümünü Temizle' : 'Evet, Havuzu Temizle',
            ),
          ),
        ],
      ),
    );

    if (action == 'pool') {
      final removedItems = List<Map<String, String>>.from(_drawPool);
      _drawPool.clear();
      for (final item in removedItems) {
        final key =
            '${(item['ad'] ?? '').trim().toUpperCase()}||${(item['kulup'] ?? '').trim().toUpperCase()}';
        final stillInGroups = widget.tournament.players.any(
          (p) => '${p.ad.trim().toUpperCase()}||${p.kulup.trim().toUpperCase()}' == key,
        );
        if (!stillInGroups) {
          _savedSeedAssignments.remove(key);
        }
      }
      widget.onChanged();
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isSchoolMode
                  ? 'Takım havuzundaki $poolCount kura bekleyen kayıt temizlendi.'
                  : 'Sporcu havuzundaki $poolCount kura bekleyen kayıt temizlendi.',
            ),
          ),
        );
      }
    } else if (action == 'all') {
      _clearAllDrawSlots();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isSchoolMode
                  ? 'Takım havuzu ve tüm gruplar eksiksiz temizlendi.'
                  : 'Sporcu havuzu ve tüm gruplar eksiksiz temizlendi.',
            ),
          ),
        );
      }
    }
  }

  bool get _isSchoolMode => widget.mode.isTeamMode;
  String get _storeCat => widget.mode.storeKey(widget.tournament.category);

  String get _entitySingular => _isSchoolMode ? 'Okul Takımı' : 'Sporcu';
  String get _entityPlural => _isSchoolMode ? 'Takımlar' : 'Sporcular';
  String get _orgLabel => _isSchoolMode ? 'Okul / İl' : 'Kulüp / İl';

  void _syncRosterToTournamentSlot(String code, SchoolTeamRoster roster) {
    final idx = widget.tournament.players.indexWhere((p) => p.kura == code);
    final label = roster.schoolName.trim();
    final coach = roster.coachName.trim();
    if (idx != -1) {
      widget.tournament.players[idx] = PlayerEntry(
        kura: code,
        ad: label,
        kulup: label,
        antrenor: coach,
      );
    } else {
      widget.tournament.players.add(PlayerEntry(
        kura: code,
        ad: label,
        kulup: label,
        antrenor: coach,
      ));
    }
  }

  String? _findFirstEmptyCode() {
    for (final p in widget.tournament.players) {
      if (p.ad.trim().isEmpty) {
        return p.kura;
      }
    }
    return null;
  }

  Future<void> _openAddToPoolDialog() async {
    final nameCtrl = TextEditingController();
    final orgCtrl = TextEditingController();
    final coachCtrl = TextEditingController();

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isSchoolMode ? 'Kura Havuzuna Okul Takımı Ekle' : 'Kura Havuzuna Sporcu Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                inputFormatters: [TrUpperCaseFormatter()],
              controller: nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: _isSchoolMode
                    ? 'Okul / Takım Adı (örn. TOPHANE MTAL)'
                    : 'Sporcu Adı Soyadı',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
                inputFormatters: [TrUpperCaseFormatter()],
              controller: orgCtrl,
              decoration: InputDecoration(
                labelText: _orgLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
                inputFormatters: [TrUpperCaseFormatter()],
              controller: coachCtrl,
              decoration: InputDecoration(
                labelText: _isSchoolMode ? 'Antrenör / İdareci' : 'Antrenör',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton.icon(
            onPressed: () {
              final ad = trUpper(nameCtrl.text.trim());
              if (ad.isEmpty) return;
              _drawPool.add({
                'ad': ad,
                'kulup': trUpper(orgCtrl.text.trim()),
                'antrenor': trUpper(coachCtrl.text.trim()),
              });
              Navigator.pop(ctx, true);
            },
            icon: const Icon(Icons.add),
            label: const Text('Havuz Listesine Ekle'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    orgCtrl.dispose();
    coachCtrl.dispose();

    if (added == true) {
      widget.onChanged();
      setState(() {});
    }
  }

  void _addTeamToPool({
    required String teamName,
    required String kulup,
    required String antrenor,
    required List<String> playersList,
  }) {
    final cleanTeam = trUpper(teamName.trim());
    if (cleanTeam.isEmpty) return;
    final cleanKulup = trUpper(kulup.trim());
    final cleanAntrenor = trUpper(antrenor.trim());
    final cleanPlayers = [
      for (final p in playersList)
        if (p.trim().isNotEmpty) trUpper(p.trim()),
    ];
    final rosterText = cleanPlayers.join(', ');

    // Takim yalnizca havuza (kura bekleyen listeye) eklenir;
    // kullanici "Kura Cek" diyene kadar hicbir gruba yerlestirilmez.
    _drawPool.add({
      'ad': cleanTeam,
      'kulup': cleanKulup,
      'antrenor': cleanAntrenor,
      'sporcular': rosterText,
    });
    widget.onChanged();
  }

  Future<void> _openBulkPasteDialog() async {
    if (_isSchoolMode) {
      final teamCtrl = TextEditingController();
      final teamFocus = FocusNode();
      final kulupCtrl = TextEditingController();
      final kulupFocus = FocusNode();
      final antrenorCtrl = TextEditingController();
      final antrenorFocus = FocusNode();
      final antrenor2Ctrl = TextEditingController();
      final antrenor2Focus = FocusNode();
      final playerCtrls = List.generate(8, (_) => TextEditingController());
      final playerFocuses = List.generate(8, (_) => FocusNode());
      final bulkLinesCtrl = TextEditingController();

      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (innerCtx, setDialogState) => AlertDialog(
            title: const Text('Toplu Okul Takımı ve Sporcu Aktar'),
            content: SizedBox(
              width: 540,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      inputFormatters: [TrUpperCaseFormatter()],
                      controller: teamCtrl,
                      focusNode: teamFocus,
                      autofocus: true,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => kulupFocus.requestFocus(),
                      decoration: const InputDecoration(
                        labelText: 'Okul / Takım Adı',
                        hintText: 'Örn: TOPHANE MTAL',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      inputFormatters: [TrUpperCaseFormatter()],
                      controller: kulupCtrl,
                      focusNode: kulupFocus,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => antrenorFocus.requestFocus(),
                      decoration: const InputDecoration(
                        labelText: 'Kulüp / İl',
                        hintText: 'Örn: BURSA',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            inputFormatters: [TrUpperCaseFormatter()],
                            controller: antrenorCtrl,
                            focusNode: antrenorFocus,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) => antrenor2Focus.requestFocus(),
                            decoration: const InputDecoration(
                              labelText: 'Antrenör / İdareci',
                              hintText: 'Örn: AHMET YILMAZ',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            inputFormatters: [TrUpperCaseFormatter()],
                            controller: antrenor2Ctrl,
                            focusNode: antrenor2Focus,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) => playerFocuses[0].requestFocus(),
                            decoration: const InputDecoration(
                              labelText: 'Antrenör / İdareci 2',
                              hintText: 'İsteğe bağlı 2. idareci',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Takım Sporcuları (En fazla 8 sporcu):',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                    ),
                    const SizedBox(height: 6),
                    for (int row = 0; row < 4; row++) ...[
                      Row(
                        children: [
                          for (int col = 0; col < 2; col++) ...[
                            if (col > 0) const SizedBox(width: 8),
                            Expanded(
                              child: Builder(
                                builder: (fieldCtx) {
                                  final pIdx = row * 2 + col;
                                  return TextField(
                                    inputFormatters: [TrUpperCaseFormatter()],
                                    controller: playerCtrls[pIdx],
                                    focusNode: playerFocuses[pIdx],
                                    textInputAction: pIdx < 7
                                        ? TextInputAction.next
                                        : TextInputAction.done,
                                    onSubmitted: (_) {
                                      if (pIdx < 7) {
                                        playerFocuses[pIdx + 1].requestFocus();
                                      }
                                    },
                                    decoration: InputDecoration(
                                      labelText: '${pIdx + 1}. Sporcu',
                                      border: const OutlineInputBorder(),
                                      isDense: true,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (row < 3) const SizedBox(height: 6),
                    ],
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 6),
                    const Text(
                      'İsteğe Bağlı Çoklu Satır Yapıştır (Okul; Kulüp; Antrenör; Sporcu 1..8):',
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                      controller: bulkLinesCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: 'TOPHANE MTAL; BURSA; AHMET YILMAZ; ALİ VELİ, AYŞE KAYA',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('İptal'),
              ),
              FilledButton.icon(
                onPressed: () {
                  int count = 0;
                  final enteredPlayers = [
                    for (final c in playerCtrls)
                      if (c.text.trim().isNotEmpty) c.text.trim(),
                  ];
                  if (teamCtrl.text.trim().isNotEmpty) {
                    final combinedCoach = [
                      if (antrenorCtrl.text.trim().isNotEmpty) trUpper(antrenorCtrl.text.trim()),
                      if (antrenor2Ctrl.text.trim().isNotEmpty) trUpper(antrenor2Ctrl.text.trim()),
                    ].join(' / ');
                    _addTeamToPool(
                      teamName: teamCtrl.text,
                      kulup: kulupCtrl.text,
                      antrenor: combinedCoach,
                      playersList: enteredPlayers,
                    );
                    count++;
                  }

                  final lines = bulkLinesCtrl.text.split(RegExp(r'\r?\n'));
                  for (final line in lines) {
                    final trimmed = line.trim();
                    if (trimmed.isEmpty) continue;
                    final parts = trimmed.split(RegExp(r'[;|\t]'));
                    final schoolAd = parts[0].trim();
                    if (schoolAd.isEmpty) continue;
                    final k = parts.length > 1 ? parts[1].trim() : '';
                    final a = parts.length > 2 ? parts[2].trim() : '';
                    final linePlayers = <String>[];
                    for (int i = 3; i < parts.length && linePlayers.length < 8; i++) {
                      final subList = parts[i].split(RegExp(r'[,/]'));
                      for (final sp in subList) {
                        if (sp.trim().isNotEmpty && linePlayers.length < 8) {
                          linePlayers.add(sp.trim());
                        }
                      }
                    }
                    _addTeamToPool(
                      teamName: schoolAd,
                      kulup: k,
                      antrenor: a,
                      playersList: linePlayers,
                    );
                    count++;
                  }

                  Navigator.pop(ctx, count > 0);
                },
                icon: const Icon(Icons.playlist_add),
                label: const Text('Havuza Aktar'),
              ),
            ],
          ),
        ),
      );

      teamCtrl.dispose();
      teamFocus.dispose();
      kulupCtrl.dispose();
      kulupFocus.dispose();
      antrenorCtrl.dispose();
      antrenorFocus.dispose();
      antrenor2Ctrl.dispose();
      antrenor2Focus.dispose();
      for (final c in playerCtrls) {
        c.dispose();
      }
      for (final f in playerFocuses) {
        f.dispose();
      }
      bulkLinesCtrl.dispose();
      if (ok == true) {
        setState(() {});
      }
      return;
    }

    final clubCtrl = TextEditingController();
    final coachCtrl = TextEditingController();
    final bulkCtrl = TextEditingController(text: '1. ');
    bulkCtrl.selection = const TextSelection.collapsed(offset: 3);
    bool isFormatting = false;

    String formatNumberedLines(String raw) {
      final lines = raw.split('\n');
      final formatted = <String>[];
      for (int i = 0; i < lines.length; i++) {
        final stripped = lines[i].replaceFirst(RegExp(r'^\s*\d+\.\s*'), '');
        formatted.add('${i + 1}. $stripped');
      }
      return formatted.join('\n');
    }

    int countFilledLines(String raw) {
      int c = 0;
      for (final line in raw.split('\n')) {
        final stripped = line.replaceFirst(RegExp(r'^\s*\d+\.\s*'), '').trim();
        if (stripped.isNotEmpty) c++;
      }
      return c;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setDialogState) {
          final enteredCount = countFilledLines(bulkCtrl.text);
          return AlertDialog(
            title: const Text('Toplu Sporcu Aktar (Kulüp Bazlı)'),
            content: SizedBox(
              width: 540,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                            controller: clubCtrl,
                            autofocus: true,
                            decoration: const InputDecoration(
                              labelText: 'Kulüp / İl',
                              hintText: 'Örn: NİLÜFER BELEDİYESPOR',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                            controller: coachCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Antrenör',
                              hintText: 'Örn: MEHMET KAYA',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Sporcu Listesi (Enter ile alt satıra geçin):',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
                        ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            '$enteredCount sporcu',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                      controller: bulkCtrl,
                      maxLines: 10,
                      minLines: 8,
                      keyboardType: TextInputType.multiline,
                      onChanged: (val) {
                        if (isFormatting) return;
                        isFormatting = true;
                        final selEnd = bulkCtrl.selection.baseOffset;
                        final beforeCursor = selEnd >= 0 && selEnd <= val.length
                            ? val.substring(0, selEnd)
                            : val;
                        final cursorLineIdx = '\n'.allMatches(beforeCursor).length;
                        final formatted = formatNumberedLines(val);

                        if (formatted != val) {
                          final formattedLines = formatted.split('\n');
                          int newOffset = 0;
                          for (int i = 0; i < cursorLineIdx && i < formattedLines.length; i++) {
                            newOffset += formattedLines[i].length + 1;
                          }
                          if (cursorLineIdx < formattedLines.length) {
                            final currentOrigLine = val.split('\n')[cursorLineIdx];
                            final origLineStart = beforeCursor.lastIndexOf('\n') + 1;
                            final posInOrigLine = selEnd - origLineStart;
                            final origPrefixLen =
                                RegExp(r'^\s*\d+\.\s*').stringMatch(currentOrigLine)?.length ?? 0;
                            final newPrefixLen = '${cursorLineIdx + 1}. '.length;
                            final delta = newPrefixLen - origPrefixLen;
                            final targetInLine = (posInOrigLine + delta)
                                .clamp(newPrefixLen, formattedLines[cursorLineIdx].length);
                            newOffset += targetInLine;
                          } else {
                            newOffset = formatted.length;
                          }
                          bulkCtrl.value = TextEditingValue(
                            text: formatted,
                            selection: TextSelection.collapsed(
                              offset: newOffset.clamp(0, formatted.length),
                            ),
                          );
                        }
                        isFormatting = false;
                        setDialogState(() {});
                      },
                      decoration: const InputDecoration(
                        hintText: '1. ALİ YILMAZ\n2. AYŞE DEMİR\n3. MEHMET ÖZ',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('İptal'),
              ),
              FilledButton.icon(
                onPressed: () {
                  int count = 0;
                  final sharedClub = trUpper(clubCtrl.text.trim());
                  final sharedCoach = trUpper(coachCtrl.text.trim());

                  final lines = bulkCtrl.text.split(RegExp(r'\r?\n'));
                  for (final line in lines) {
                    final cleanedLine = line.replaceFirst(RegExp(r'^\s*\d+\.\s*'), '').trim();
                    if (cleanedLine.isEmpty) continue;
                    final parts = cleanedLine.split(RegExp(r'[;|\t]'));
                    final ad = trUpper(parts[0].trim());
                    if (ad.isEmpty) continue;
                    final kulup = parts.length > 1 && parts[1].trim().isNotEmpty
                        ? trUpper(parts[1].trim())
                        : sharedClub;
                    final antrenor = parts.length > 2 && parts[2].trim().isNotEmpty
                        ? trUpper(parts[2].trim())
                        : sharedCoach;
                    _drawPool.add({
                      'ad': ad,
                      'kulup': kulup,
                      'antrenor': antrenor,
                    });
                    count++;
                  }
                  Navigator.pop(ctx, count > 0);
                },
                icon: const Icon(Icons.playlist_add),
                label: const Text('Havuza Aktar'),
              ),
            ],
          );
        },
      ),
    );

    clubCtrl.dispose();
    coachCtrl.dispose();
    bulkCtrl.dispose();
    if (ok == true) {
      widget.onChanged();
      setState(() {});
    }
  }

  void _runDraw() {
    if (!_isSchoolMode) {
      _openIlDrawDialog();
      return;
    }
    final t = widget.tournament;
    final poolSnapshot = [
      for (final item in _drawPool) Map<String, String>.from(item),
    ];
    final conflicts = t.drawRemainingPlayers(
      _drawPool,
      keepSeeds: _keepSeeds,
      avoidSameClub: _avoidSameClub,
    );
    for (final p in t.players) {
      final adUp = p.ad.trim().toUpperCase();
      if (adUp.isEmpty) continue;
      final matched = poolSnapshot.cast<Map<String, String>?>().firstWhere(
        (e) => (e?['ad'] ?? '').trim().toUpperCase() == adUp,
        orElse: () => null,
      );
      if (matched != null) {
        final rawPlayers = (matched['sporcular'] ?? '')
            .split(',')
            .map((e) => trUpper(e.trim()))
            .where((e) => e.isNotEmpty)
            .toList();
        final rawCoaches = (matched['antrenor'] ?? '')
            .split('/')
            .map((e) => trUpper(e.trim()))
            .where((e) => e.isNotEmpty)
            .toList();
        SchoolSportsStore.saveRoster(
          category: _storeCat,
          roster: SchoolTeamRoster(
            teamCode: p.kura,
            schoolName: p.ad.trim(),
            players: rawPlayers,
            coaches: rawCoaches,
          ),
        );
      }
    }
    _drawPool.clear();
    widget.onChanged();
    setState(() {});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            conflicts > 0
                ? 'Kura çekildi ve fikstür oluşturuldu ($conflicts kulüp çakışma uyarısı).'
                : 'Kura çekildi ve fikstür çakışmasız oluşturuldu!',
          ),
        ),
      );
    }
  }

  Future<void> _openRegulationDialog() async {
    final totalEntries = _allIlPlayers().length;
    final filterCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setDlg) {
          final cs = Theme.of(innerCtx).colorScheme;
          final isDark = Theme.of(innerCtx).brightness == Brightness.dark;
          final q = filterCtrl.text.trim();
          final allCounts = List<int>.generate(62, (i) => i + 3); // 3..64
          final visibleCounts = q.isEmpty
              ? allCounts
              : allCounts.where((n) => '$n'.contains(q)).toList();

          final hasActiveRow =
              totalEntries >= RegulationByeTable.minEntries &&
              totalEntries <= RegulationByeTable.maxEntries;
          final activeByeNums = hasActiveRow
              ? RegulationByeTable.byeNumbersFor(totalEntries)
              : const <int>[];
          final activeByeCodes = hasActiveRow
              ? RegulationByeTable.byeSlotCodesFor(totalEntries)
              : const <String>[];

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            titlePadding: const EdgeInsets.fromLTRB(20, 16, 16, 10),
            contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            title: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: cs.primaryContainer,
                  child: Icon(Icons.table_chart_rounded, size: 20, color: cs.primary),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FERDİ MÜSABAKALARDA UYGULANACAK EŞLEŞME / AKIŞ ŞEMASI',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                      ),
                      Text(
                        'Regülasyon Sistemi — 3 ile 64 Sporcu Arası BAY Yerleşim Tablosu (A1=1 ... P4=64)',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            content: SizedBox(
              width: 920,
              height: 580,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasActiveRow)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.teal.withOpacity(isDark ? 0.18 : 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.teal.withOpacity(0.55)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline_rounded, size: 18, color: Colors.teal.shade700),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              activeByeNums.isEmpty
                                  ? 'Mevcut sporcu sayınız ($totalEntries): Tam sayı tablosu — BAY yok.'
                                  : 'Mevcut sporcu sayınız ($totalEntries): ${activeByeNums.length} BAY  •  Sıra No: ${activeByeNums.join(', ')}  •  Grup Kodu: ${activeByeCodes.join(', ')}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.tealAccent.shade100 : Colors.teal.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      SizedBox(
                        width: 240,
                        child: TextField(
                          controller: filterCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setDlg(() {}),
                          decoration: InputDecoration(
                            hintText: 'Sporcu sayısı ara (örn. 27)...',
                            prefixIcon: const Icon(Icons.search, size: 18),
                            suffixIcon: q.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 16),
                                    onPressed: () {
                                      filterCtrl.clear();
                                      setDlg(() {});
                                    },
                                  )
                                : null,
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sarı satırlar tam sayı tablolarıdır (4, 8, 16, 32, 64). Numaralandırma: A1=1, A2=2, A3=3, A4=4, B1=5 ... H4=32 ... P4=64.',
                          style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Tablo Baslik Satiri
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer.withOpacity(isDark ? 0.55 : 0.75),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: const Row(
                      children: [
                        SizedBox(
                          width: 96,
                          child: Text(
                            'Sporcu Sayısı',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                          ),
                        ),
                        SizedBox(
                          width: 82,
                          child: Text(
                            'BAY Sayısı',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                          ),
                        ),
                        Expanded(
                          flex: 5,
                          child: Text(
                            'BAY Sıraları (Kura Numaraları)',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          flex: 5,
                          child: Text(
                            'Grup Kodu Karşılığı (A1–P4)',
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Tablo Govdesi
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: cs.outlineVariant),
                          right: BorderSide(color: cs.outlineVariant),
                          bottom: BorderSide(color: cs.outlineVariant),
                        ),
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
                      ),
                      child: ListView.separated(
                        itemCount: visibleCounts.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: cs.outlineVariant.withOpacity(0.55),
                        ),
                        itemBuilder: (_, idx) {
                          final n = visibleCounts[idx];
                          final isFull = RegulationByeTable.fullBracketSizes.contains(n);
                          final isCurrent = n == totalEntries;
                          final byeCnt = RegulationByeTable.byeCountFor(n);
                          final byeNums = RegulationByeTable.byeNumbersFor(n);
                          final byeCodes = RegulationByeTable.byeSlotCodesFor(n);

                          Color? rowBg;
                          if (isFull) {
                            rowBg = isDark
                                ? const Color(0xFFFFD600).withOpacity(0.24)
                                : const Color(0xFFFFF176).withOpacity(0.75);
                          } else if (isCurrent) {
                            rowBg = Colors.teal.withOpacity(isDark ? 0.22 : 0.14);
                          } else if (idx.isOdd) {
                            rowBg = cs.surfaceContainerHighest.withOpacity(0.22);
                          }

                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: rowBg,
                              border: isCurrent
                                  ? Border.all(color: Colors.teal, width: 1.5)
                                  : null,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 96,
                                  child: Text(
                                    '$n',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: (isFull || isCurrent)
                                          ? FontWeight.w900
                                          : FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 82,
                                  child: Text(
                                    '$byeCnt',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: byeCnt == 0
                                          ? Colors.teal.shade700
                                          : cs.onSurface,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 5,
                                  child: Text(
                                    byeNums.isEmpty
                                        ? 'Tam Sayı (BAY Yok)'
                                        : byeNums.join('  •  '),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isFull ? FontWeight.w800 : FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 5,
                                  child: Text(
                                    byeCodes.isEmpty
                                        ? '—'
                                        : byeCodes.join(', '),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? cs.primary
                                          : cs.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Kapat'),
              ),
            ],
          );
        },
      ),
    );

    filterCtrl.dispose();
  }

  Future<void> _openIlDrawDialog() async {
    final t = widget.tournament;
    bool keepExisting = _keepSeeds;
    bool avoidClub = _avoidSameClub;
    bool applyRegByes = _useRegulationByes;
    final searchCtrl = TextEditingController();

    // Aday sporcular: havuzdakiler + listede mevcut olanlar (tekrarsiz)
    final candidates = <Map<String, String>>[];
    final seen = <String>{};
    void addCandidate(String ad, String kulup, String antrenor) {
      final a = ad.trim();
      if (a.isEmpty) return;
      final k = kulup.trim();
      final key = '${a.toUpperCase()}||${k.toUpperCase()}';
      if (seen.add(key)) {
        candidates.add({'ad': a, 'kulup': k, 'antrenor': antrenor.trim()});
      }
    }

    for (final item in _drawPool) {
      addCandidate(
        item['ad'] ?? '',
        item['kulup'] ?? '',
        item['antrenor'] ?? '',
      );
    }
    for (final p in t.players) {
      if (p.ad.trim().isNotEmpty && !t.isBay(p.kura)) {
        addCandidate(p.ad, p.kulup, p.antrenor);
      }
    }

    String keyOf(Map<String, String> c) =>
        '${(c['ad'] ?? '').toUpperCase()}||${(c['kulup'] ?? '').toUpperCase()}';

    // key -> 1 (Seri Basi 1) veya 2 (Seri Basi 2)
    // Onceki kuralarda isaretlenmis seri baslarini koru
    final candidateKeys = {for (final c in candidates) keyOf(c)};
    final Map<String, int> seedAssignments = {
      for (final e in _savedSeedAssignments.entries)
        if (candidateKeys.contains(e.key)) e.key: e.value,
    };

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setDialogState) {
          final q = searchCtrl.text.trim().toUpperCase();
          final filtered = q.isEmpty
              ? candidates
              : candidates.where((c) {
                  final ad = (c['ad'] ?? '').toUpperCase();
                  final k = (c['kulup'] ?? '').toUpperCase();
                  return ad.contains(q) || k.contains(q);
                }).toList();

          final s1Count = seedAssignments.values.where((v) => v == 1).length;
          final s2Count = seedAssignments.values.where((v) => v == 2).length;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: const Row(
              children: [
                Icon(Icons.casino_outlined),
                SizedBox(width: 10),
                Text('Kura Çekimi ve Seri Başı Seçimi'),
              ],
            ),
            content: SizedBox(
              width: 580,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Toplam aday sporcu: ${candidates.length} • Kura kapasitesi: ${t.players.length}',
                      style: Theme.of(innerCtx).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: avoidClub,
                      onChanged: (v) => setDialogState(() => avoidClub = v ?? true),
                      title: const Text(
                        'Aynı kulüp sporcuları grupta ve ilk elemede eşleşmesin',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: keepExisting,
                      onChanged: (v) => setDialogState(() => keepExisting = v ?? false),
                      title: const Text(
                        'Yerleşmiş sporcuların kura yerini koru',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: const Text(
                        'İşaretliyse: Daha önce gruplara yerleşen sporcular sabit kalır, sadece yeni eklenenler boş yerlere dağıtılır. İşaretsizse: Herkes baştan karıştırılır.',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: applyRegByes,
                      onChanged: (v) => setDialogState(() => applyRegByes = v ?? true),
                      title: const Text(
                        'Resmi Regülasyon BAY yerleşimini uygula (3–64 sporcu)',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                        () {
                          final cnt = candidates.length;
                          if (t.groupSize == 4 &&
                              RegulationByeTable.fullBracketSizes.contains(t.players.length) &&
                              cnt >= RegulationByeTable.minEntries &&
                              cnt < t.players.length &&
                              RegulationByeTable.drawSizeFor(cnt) == t.players.length) {
                            final codes = RegulationByeTable.byeSlotCodesFor(cnt);
                            return 'Eksik ${codes.length} BAY şu sıralara yerleşir: ${codes.join(', ')}';
                          }
                          return "4, 8, 16, 32 veya 64 kişilik 4'erli gruplarda eksik sporcuları regülasyon tablosuna göre BAY bırakır.";
                        }(),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Sporcu Listesi (Varsa Seri Başlarını Yanından İşaretleyin):',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                        ),
                        if (seedAssignments.isNotEmpty)
                          TextButton(
                            onPressed: () => setDialogState(() => seedAssignments.clear()),
                            child: const Text('Seçimleri Temizle', style: TextStyle(fontSize: 12)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (candidates.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Henüz havuzda veya listede sporcu yok. Önce sporcuları ekleyin.',
                          style: TextStyle(fontSize: 12.5, color: Colors.orange),
                        ),
                      )
                    else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                              controller: searchCtrl,
                              onChanged: (_) => setDialogState(() {}),
                              decoration: const InputDecoration(
                                hintText: 'Sporcu veya kulüp ara...',
                                prefixIcon: Icon(Icons.search, size: 18),
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: Colors.amber.withOpacity(0.22),
                            label: Text(
                              'Seri 1: $s1Count',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber.shade900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Chip(
                            visualDensity: VisualDensity.compact,
                            backgroundColor: Colors.blueGrey.withOpacity(0.18),
                            label: Text(
                              'Seri 2: $s2Count',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueGrey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 280,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Theme.of(innerCtx).colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (listCtx, idx) {
                            final c = filtered[idx];
                            final k = keyOf(c);
                            final assigned = seedAssignments[k];
                            final clubTxt = (c['kulup'] ?? '').trim();

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 26,
                                    child: Text(
                                      '${idx + 1}.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Theme.of(listCtx).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c['ad'] ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (clubTxt.isNotEmpty)
                                          Text(
                                            clubTxt,
                                            style: Theme.of(listCtx).textTheme.bodySmall,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ChoiceChip(
                                    label: const Text(
                                      'Seri 1',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    selected: assigned == 1,
                                    selectedColor: Colors.amber.withOpacity(0.35),
                                    onSelected: (sel) => setDialogState(() {
                                      if (sel) {
                                        seedAssignments[k] = 1;
                                      } else if (seedAssignments[k] == 1) {
                                        seedAssignments.remove(k);
                                      }
                                    }),
                                  ),
                                  const SizedBox(width: 6),
                                  ChoiceChip(
                                    label: const Text(
                                      'Seri 2',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    selected: assigned == 2,
                                    selectedColor: Colors.blueGrey.withOpacity(0.28),
                                    onSelected: (sel) => setDialogState(() {
                                      if (sel) {
                                        seedAssignments[k] = 2;
                                      } else if (seedAssignments[k] == 2) {
                                        seedAssignments.remove(k);
                                      }
                                    }),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('İptal'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.casino_outlined),
                label: const Text('Kurayı Çek'),
              ),
            ],
          );
        },
      ),
    );

    searchCtrl.dispose();
    if (ok != true) return;

    _keepSeeds = keepExisting;
    _avoidSameClub = avoidClub;
    _useRegulationByes = applyRegByes;

    _savedSeedAssignments
      ..clear()
      ..addAll(seedAssignments);

    final seed1List = <Map<String, String>>[];
    final seed2List = <Map<String, String>>[];
    for (final c in candidates) {
      final k = keyOf(c);
      if (_savedSeedAssignments[k] == 1) {
        seed1List.add(c);
      } else if (_savedSeedAssignments[k] == 2) {
        seed2List.add(c);
      }
    }
    t.useSeeds = _savedSeedAssignments.isNotEmpty;

    final conflicts = t.drawRemainingPlayers(
      _drawPool,
      keepSeeds: _keepSeeds,
      avoidSameClub: _avoidSameClub,
      seed1List: seed1List,
      seed2List: seed2List,
    );
    bool regApplied = false;
    if (_useRegulationByes) {
      regApplied = RegulationByeTable.applyToTournament(
        t,
        avoidSameClub: _avoidSameClub,
        protectedSeedKeys: _savedSeedAssignments.keys.toSet(),
      );
    }
    _drawPool.clear();
    widget.onChanged();
    setState(() {});
    if (mounted) {
      final regNote = regApplied ? ' (Regülasyon BAY yerleşimi uygulandı)' : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            conflicts > 0
                ? 'Kura çekildi ve fikstür oluşturuldu ($conflicts zorunlu kulüp çakışması)$regNote.'
                : 'Kura çekildi ve fikstür çakışmasız oluşturuldu$regNote!',
          ),
        ),
      );
    }
  }

  Future<void> _confirmClearAllGroups() async {
    final t = widget.tournament;
    final groupPlayersCount = t.players
        .where((p) => p.ad.trim().isNotEmpty && !t.isBay(p.kura))
        .length;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.folder_delete_outlined, color: Colors.deepOrange),
            SizedBox(width: 10),
            Text('Tüm Grupları Temizle'),
          ],
        ),
        content: Text(
          'Bu işlem tüm gruplardaki yerleşmiş kayıtları ve ilgili maç sonuçlarını temizleyecektir.\n\n'
          '• Gruplardaki dolu kayıt: $groupPlayersCount\n'
          '• Havuzdaki sporcular: ${_drawPool.length} (SİLİNMEZ, korunur)\n\n'
          'Tüm grupları temizlemek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.folder_delete_outlined, size: 18),
            label: const Text('Evet, Grupları Temizle'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      for (final p in widget.tournament.players) {
        if (_isSchoolMode) {
          final roster = SchoolSportsStore.rosterFor(
            category: _storeCat,
            teamCode: p.kura,
          );
          final schoolTitle = roster.schoolName.trim().isNotEmpty
              ? roster.schoolName.trim()
              : p.ad.trim();
          if (schoolTitle.isNotEmpty && !t.isBay(p.kura)) {
            final coachStr = roster.coachName.trim().isNotEmpty
                ? roster.coachName.trim()
                : p.antrenor.trim();
            final rosterText = roster.activePlayers.join(', ');
            final alreadyInPool = _drawPool.any(
              (e) => (e['ad'] ?? '').trim().toUpperCase() == schoolTitle.toUpperCase(),
            );
            if (!alreadyInPool) {
              _drawPool.add({
                'ad': schoolTitle,
                'kulup': p.kulup.trim(),
                'antrenor': coachStr,
                'sporcular': rosterText,
              });
            }
          }
        } else {
          final adClean = p.ad.trim();
          if (adClean.isNotEmpty && !t.isBay(p.kura)) {
            final alreadyInPool = _drawPool.any(
              (e) =>
                  (e['ad'] ?? '').trim().toUpperCase() == adClean.toUpperCase() &&
                  (e['kulup'] ?? '').trim().toUpperCase() == p.kulup.trim().toUpperCase(),
            );
            if (!alreadyInPool) {
              _drawPool.add({
                'ad': adClean,
                'kulup': p.kulup.trim(),
                'antrenor': p.antrenor.trim(),
              });
            }
          }
        }
        p.ad = '';
        p.kulup = '';
        p.antrenor = '';
        if (_isSchoolMode) {
          SchoolSportsStore.saveRoster(
            category: _storeCat,
            roster: SchoolTeamRoster(teamCode: p.kura),
          );
        }
      }
      widget.tournament.rebuildFixture(clearResults: true);
      widget.onChanged();
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isSchoolMode
                  ? 'Tüm gruplar temizlendi; takımlar Takım Havuzunda korundu.'
                  : 'Tüm gruplar temizlendi; havuzdaki sporcular korundu.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _confirmClearSingleGroup(String groupLetter) async {
    final t = widget.tournament;
    final groupSlots = t.players.where((p) => p.kura.startsWith(groupLetter)).toList();
    final filledInGroup = groupSlots
        .where((p) => p.ad.trim().isNotEmpty && !t.isBay(p.kura))
        .length;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            const SizedBox(width: 10),
            Text(t.isLeague ? 'Grubu Temizle' : '$groupLetter Grubu Temizle'),
          ],
        ),
        content: Text(
          '${t.isLeague ? "Bu gruptaki" : "$groupLetter grubundaki"} yerleşmiş kayıtlar ($filledInGroup dolu / ${groupSlots.length} sıra) ve bu gruba ait maç skorları temizlenecektir.\n\n'
          'Grubu temizlemek istediğinize emin misiniz?',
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
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Evet, Temizle'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final groupMatchNos = t.fixture
          .where((m) => m.stage == 'G' && m.grup == groupLetter)
          .map((m) => m.no)
          .toSet();
      for (final mNo in groupMatchNos) {
        t.clearResult(mNo);
      }
      for (final p in groupSlots) {
        if (_isSchoolMode) {
          final roster = SchoolSportsStore.rosterFor(
            category: _storeCat,
            teamCode: p.kura,
          );
          final schoolTitle = roster.schoolName.trim().isNotEmpty
              ? roster.schoolName.trim()
              : p.ad.trim();
          if (schoolTitle.isNotEmpty && !t.isBay(p.kura)) {
            final coachStr = roster.coachName.trim().isNotEmpty
                ? roster.coachName.trim()
                : p.antrenor.trim();
            final rosterText = roster.activePlayers.join(', ');
            final alreadyInPool = _drawPool.any(
              (e) => (e['ad'] ?? '').trim().toUpperCase() == schoolTitle.toUpperCase(),
            );
            if (!alreadyInPool) {
              _drawPool.add({
                'ad': schoolTitle,
                'kulup': p.kulup.trim(),
                'antrenor': coachStr,
                'sporcular': rosterText,
              });
            }
          }
        }
        p.ad = '';
        p.kulup = '';
        p.antrenor = '';
        if (_isSchoolMode) {
          SchoolSportsStore.saveRoster(
            category: _storeCat,
            roster: SchoolTeamRoster(teamCode: p.kura),
          );
        }
      }
      t.applyAutoByes();
      widget.onChanged();
      setState(() {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.isLeague ? 'Grup temizlendi.' : '$groupLetter grubu temizlendi.')),
        );
      }
    }
  }

  Future<void> _confirmClearAllDrawSlots() async {
    final t = widget.tournament;
    final filledCount = t.players
        .where((p) => p.ad.trim().isNotEmpty && !t.isBay(p.kura))
        .length;
    final poolCount = _drawPool.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text('Tüm Kuraları Temizle'),
          ],
        ),
        content: Text(
          'Bu işlem tüm kura sıralarını, havuzdaki kayıtları ve maç sonuçlarını temizleyecektir.\n\n'
          '• Yerleşmiş kayıt: $filledCount\n'
          '• Havuzda bekleyen: $poolCount\n\n'
          'Devam etmek istediğinize emin misiniz?',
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
            icon: const Icon(Icons.delete_sweep_outlined, size: 18),
            label: const Text('Evet, Temizle'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _clearAllDrawSlots();
    }
  }

  void _clearAllDrawSlots() {
    _savedSeedAssignments.clear();
    _drawPool.clear();
    if (_isSchoolMode) {
      SchoolSportsStore.clearCategories([_storeCat]);
    }
    for (final p in widget.tournament.players) {
      p.ad = '';
      p.kulup = '';
      p.antrenor = '';
      if (_isSchoolMode) {
        SchoolSportsStore.saveRoster(
          category: _storeCat,
          roster: SchoolTeamRoster(teamCode: p.kura),
        );
      }
    }
    widget.tournament.rebuildFixture(clearResults: true);
    widget.onChanged();
    setState(() {});
  }

  Future<void> _openAddOrEditTeamDialog({String? initialCode}) async {
    String targetCode = initialCode ?? _findFirstEmptyCode() ?? '';
    if (targetCode.isEmpty && widget.tournament.players.isNotEmpty) {
      targetCode = widget.tournament.players.first.kura;
    }
    if (targetCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önce Turnuva sayfasından grup/takım kapasitesi belirleyin.')),
      );
      return;
    }

    final result = await showDialog<({String slot, SchoolTeamRoster roster})>(
      context: context,
      builder: (_) => _SchoolTeamEditDialog(
        tournament: widget.tournament,
        mode: widget.mode,
        initialCode: initialCode,
        targetCode: targetCode,
      ),
    );

    if (result != null) {
      SchoolSportsStore.saveRoster(
        category: _storeCat,
        roster: result.roster,
      );
      _syncRosterToTournamentSlot(result.slot, result.roster);
      widget.tournament.applyAutoByes();
      widget.onChanged();
      setState(() {});
    }
  }

  Future<void> _confirmClearTeam(String code) async {
    final roster = SchoolSportsStore.rosterFor(category: _storeCat, teamCode: code);
    final slot = widget.tournament.players.cast<PlayerEntry?>().firstWhere(
          (p) => p?.kura == code,
          orElse: () => null,
        );
    final teamName = roster.schoolName.trim().isNotEmpty
        ? roster.schoolName.trim()
        : (slot?.ad.trim() ?? code);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            SizedBox(width: 10),
            Text('Takımı Temizle'),
          ],
        ),
        content: Text('"$teamName" ($code) takımını ve kadrosunu silmek istediğinize emin misiniz?'),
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
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Evet, Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      _clearTeam(code);
    }
  }

  void _clearTeam(String code) {
    final emptyRoster = SchoolTeamRoster(teamCode: code);
    SchoolSportsStore.saveRoster(
      category: _storeCat,
      roster: emptyRoster,
    );
    _syncRosterToTournamentSlot(code, emptyRoster);
    widget.onChanged();
    setState(() {});
  }

  Future<void> _editIndividualPlayer(PlayerEntry entry) async {
    final oldKey =
        '${entry.ad.trim().toUpperCase()}||${entry.kulup.trim().toUpperCase()}';
    final nameCtrl = TextEditingController(text: entry.ad);
    final clubCtrl = TextEditingController(text: entry.kulup);
    final coachCtrl = TextEditingController(text: entry.antrenor);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${entry.kura} — Sporcu Düzenle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              inputFormatters: [TrUpperCaseFormatter()],
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Sporcu Adı Soyadı',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              inputFormatters: [TrUpperCaseFormatter()],
              controller: clubCtrl,
              decoration: const InputDecoration(
                labelText: 'Kulüp / İl',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              inputFormatters: [TrUpperCaseFormatter()],
              controller: coachCtrl,
              decoration: const InputDecoration(
                labelText: 'Antrenör',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final newAd = trUpper(nameCtrl.text.trim());
              final newClub = trUpper(clubCtrl.text.trim());
              final newCoach = trUpper(coachCtrl.text.trim());
              final idx = widget.tournament.players.indexWhere((p) => p.kura == entry.kura);
              if (idx != -1) {
                widget.tournament.players[idx] = PlayerEntry(
                  kura: entry.kura,
                  ad: newAd,
                  kulup: newClub,
                  antrenor: newCoach,
                );
              }
              final newKey = '${newAd.toUpperCase()}||${newClub.toUpperCase()}';
              if (oldKey != newKey && _savedSeedAssignments.containsKey(oldKey)) {
                final seedVal = _savedSeedAssignments.remove(oldKey)!;
                if (newAd.isNotEmpty) {
                  _savedSeedAssignments[newKey] = seedVal;
                }
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    clubCtrl.dispose();
    coachCtrl.dispose();

    if (saved == true) {
      widget.tournament.applyAutoByes();
      widget.onChanged();
      setState(() {});
    }
  }

  Future<void> _editPoolPlayerDialog(int poolIdx) async {
    if (poolIdx < 0 || poolIdx >= _drawPool.length) return;
    final item = _drawPool[poolIdx];
    final oldAd = (item['ad'] ?? '').trim();
    final oldClub = (item['kulup'] ?? '').trim();
    final oldKey = '${oldAd.toUpperCase()}||${oldClub.toUpperCase()}';

    final nameCtrl = TextEditingController(text: oldAd);
    final clubCtrl = TextEditingController(text: oldClub);
    final coachCtrl = TextEditingController(text: (item['antrenor'] ?? '').trim());

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Havuzdaki Sporcuyu Düzenle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              inputFormatters: [TrUpperCaseFormatter()],
              controller: nameCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Sporcu Adı Soyadı',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              inputFormatters: [TrUpperCaseFormatter()],
              controller: clubCtrl,
              decoration: const InputDecoration(
                labelText: 'Kulüp / İl',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              inputFormatters: [TrUpperCaseFormatter()],
              controller: coachCtrl,
              decoration: const InputDecoration(
                labelText: 'Antrenör',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () {
              final newAd = trUpper(nameCtrl.text.trim());
              if (newAd.isEmpty) return;
              final newClub = trUpper(clubCtrl.text.trim());
              final newCoach = trUpper(coachCtrl.text.trim());
              _drawPool[poolIdx] = {
                ...item,
                'ad': newAd,
                'kulup': newClub,
                'antrenor': newCoach,
              };
              final newKey = '${newAd.toUpperCase()}||${newClub.toUpperCase()}';
              if (oldKey != newKey && _savedSeedAssignments.containsKey(oldKey)) {
                final seedVal = _savedSeedAssignments.remove(oldKey)!;
                _savedSeedAssignments[newKey] = seedVal;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    clubCtrl.dispose();
    coachCtrl.dispose();

    if (saved == true) {
      setState(() {});
    }
  }

  Future<void> _editPoolTeamDialog(int poolIdx) async {
    if (poolIdx < 0 || poolIdx >= _drawPool.length) return;
    final item = _drawPool[poolIdx];
    final existingCoaches = (item['antrenor'] ?? '')
        .split('/')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final existingPlayers = (item['sporcular'] ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final teamCtrl = TextEditingController(text: (item['ad'] ?? '').trim());
    final kulupCtrl = TextEditingController(text: (item['kulup'] ?? '').trim());
    final coach1Ctrl = TextEditingController(
      text: existingCoaches.isNotEmpty ? existingCoaches[0] : '',
    );
    final coach2Ctrl = TextEditingController(
      text: existingCoaches.length > 1 ? existingCoaches[1] : '',
    );
    final playerCtrls = List.generate(
      8,
      (i) => TextEditingController(
        text: i < existingPlayers.length ? existingPlayers[i] : '',
      ),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.school_rounded, color: Color(0xFF00ACC1)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Havuzdaki Takımı Düzenle',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 540,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  inputFormatters: [TrUpperCaseFormatter()],
                  controller: teamCtrl,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Takım / Okul Adı ve İli',
                    prefixIcon: Icon(Icons.account_balance_outlined),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  inputFormatters: [TrUpperCaseFormatter()],
                  controller: kulupCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kulüp / İl',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Takım Sporcuları (En Fazla 8 Sporcu)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                for (int row = 0; row < 4; row++) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          inputFormatters: [TrUpperCaseFormatter()],
                          controller: playerCtrls[row * 2],
                          decoration: InputDecoration(
                            labelText: '${row * 2 + 1}. Sporcu',
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          inputFormatters: [TrUpperCaseFormatter()],
                          controller: playerCtrls[row * 2 + 1],
                          decoration: InputDecoration(
                            labelText: '${row * 2 + 2}. Sporcu',
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 4),
                const Text(
                  'Antrenör / İdareci Bilgileri',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        inputFormatters: [TrUpperCaseFormatter()],
                        controller: coach1Ctrl,
                        decoration: const InputDecoration(
                          labelText: '1. Antrenör / İdareci',
                          prefixIcon: Icon(Icons.sports_outlined),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        inputFormatters: [TrUpperCaseFormatter()],
                        controller: coach2Ctrl,
                        decoration: const InputDecoration(
                          labelText: '2. Antrenör / İdareci',
                          prefixIcon: Icon(Icons.badge_outlined),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          FilledButton.icon(
            onPressed: () {
              final cleanTeam = trUpper(teamCtrl.text.trim());
              if (cleanTeam.isEmpty) return;
              final cleanKulup = trUpper(kulupCtrl.text.trim());
              final combinedCoach = [
                if (coach1Ctrl.text.trim().isNotEmpty) trUpper(coach1Ctrl.text.trim()),
                if (coach2Ctrl.text.trim().isNotEmpty) trUpper(coach2Ctrl.text.trim()),
              ].join(' / ');
              final cleanPlayers = [
                for (final c in playerCtrls)
                  if (c.text.trim().isNotEmpty) trUpper(c.text.trim()),
              ];
              _drawPool[poolIdx] = {
                ...item,
                'ad': cleanTeam,
                'kulup': cleanKulup,
                'antrenor': combinedCoach,
                'sporcular': cleanPlayers.join(', '),
              };
              Navigator.pop(ctx, true);
            },
            icon: const Icon(Icons.check),
            label: const Text('Kaydet'),
          ),
        ],
      ),
    );

    teamCtrl.dispose();
    kulupCtrl.dispose();
    coach1Ctrl.dispose();
    coach2Ctrl.dispose();
    for (final c in playerCtrls) {
      c.dispose();
    }

    if (saved == true) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tournament;
    final cs = Theme.of(context).colorScheme;
    final filledCount = t.players.where((p) => p.ad.trim().isNotEmpty).length;

    return Column(
      children: [
        // Ust Baslik ve Kura Cekim Kontrol Cubugu
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _isSchoolMode ? Icons.school_rounded : Icons.groups_rounded,
                        color: _isSchoolMode ? const Color(0xFF00ACC1) : cs.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isSchoolMode
                                  ? '$_entityPlural — ${t.category}'
                                  : '${t.category} • Sporcu Kura Listesi',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              _isSchoolMode
                                  ? 'Kayıtlı $_entitySingular: $filledCount / ${t.players.length} • Havuzda bekleyen: ${_drawPool.length}'
                                  : 'Sporcu Havuzu: ${_allIlPlayers().length} sporcu (Gruplarda: $filledCount • Havuzda: ${_drawPool.length} • Kapasite: ${t.players.length})',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (!_isSchoolMode) ...[
                        OutlinedButton.icon(
                          onPressed: _openAddToPoolDialog,
                          icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                          label: const Text('Sporcu Ekle'),
                        ),
                        const SizedBox(width: 8),
                      ],
                      OutlinedButton.icon(
                        onPressed: _openBulkPasteDialog,
                        icon: const Icon(Icons.playlist_add, size: 18),
                        label: Text(_isSchoolMode ? 'Takım Ekle' : 'Toplu Sporcu Ekle'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _runDraw,
                        icon: AnimatedDrawIcon(
                          size: 20,
                          color: cs.onPrimary,
                        ),
                        label: const Text('Kura Çek'),
                      ),
                      if (!_isSchoolMode) ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _openRegulationDialog,
                          icon: const Icon(Icons.table_chart_outlined, size: 18),
                          label: const Text('Regülasyon'),
                        ),
                      ],
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => CoachPrintService.previewGroupPlayers(context, t),
                        icon: const Icon(Icons.print_outlined, size: 18),
                        label: const Text('Yazdır'),
                      ),
                      if (filledCount > 0 || _drawPool.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Tüm Kuraları Temizle',
                          icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
                          onPressed: _confirmClearAllDrawSlots,
                        ),
                      ],
                      if (filledCount > 0) ...[
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: 'Tüm Grupları Temizle',
                          icon: const Icon(Icons.folder_delete_outlined, color: Colors.deepOrange),
                          onPressed: _confirmClearAllGroups,
                        ),
                      ],
                    ],
                  ),
                  if (_drawPool.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Chip(
                          avatar: const Icon(Icons.hourglass_top_rounded, size: 16),
                          label: Text('${_drawPool.length} kayıt kura bekliyor'),
                          onDeleted: _confirmClearPool,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        _buildPlayerPoolCard(context, t, cs),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: t.groups.length,
            itemBuilder: (ctx, gIdx) {
              final g = t.groups[gIdx];
              final groupSlots = t.players
                  .where((p) => p.kura.startsWith(g))
                  .toList();
              final groupFilled = groupSlots
                  .where((p) => p.ad.trim().isNotEmpty && !t.isBay(p.kura))
                  .length;
              final groupEmpty = groupSlots.length - groupFilled;
              final accent = _isSchoolMode ? const Color(0xFF00ACC1) : cs.primary;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  key: PageStorageKey('players_group_${t.category}_$g'),
                  initiallyExpanded: t.isLeague,
                  leading: CircleAvatar(
                    backgroundColor: groupFilled > 0
                        ? accent.withOpacity(0.16)
                        : cs.surfaceContainerHigh,
                    foregroundColor: groupFilled > 0
                        ? accent
                        : cs.onSurfaceVariant,
                    child: Text(
                      g,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.isLeague ? '$g Grubu (Lig Usulü)' : '$g Grubu',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                      if (groupFilled > 0)
                        IconButton(
                          tooltip: '$g Grubunu Temizle',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                          onPressed: () => _confirmClearSingleGroup(g),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    groupFilled == 0
                        ? 'Boş Grup (0 / ${groupSlots.length})'
                        : '$groupFilled / ${groupSlots.length} Dolu${groupEmpty > 0 ? ' • $groupEmpty Boş' : ' • Tamamlandı'}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: [
                    for (final slot in groupSlots)
                      _buildPlayerSlotItem(ctx, t, cs, slot),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerPoolCard(
    BuildContext context,
    Tournament t,
    ColorScheme cs,
  ) {
    if (_isSchoolMode) {
      final placedTeams = <({
        String ad,
        String kulup,
        String antrenor,
        String sporcular,
        String? kura,
        bool inPool,
        int? poolIdx,
      })>[];

      for (final p in t.players) {
        final roster = SchoolSportsStore.rosterFor(
          category: _storeCat,
          teamCode: p.kura,
        );
        final schoolTitle = roster.schoolName.trim().isNotEmpty
            ? roster.schoolName.trim()
            : p.ad.trim();
        if (schoolTitle.isEmpty || t.isBay(p.kura)) continue;
        final activePlayers = roster.activePlayers;
        final coachStr = roster.coachName.trim().isNotEmpty
            ? roster.coachName.trim()
            : p.antrenor.trim();
        placedTeams.add((
          ad: schoolTitle,
          kulup: p.kulup.trim(),
          antrenor: coachStr,
          sporcular: activePlayers.join(', '),
          kura: p.kura,
          inPool: false,
          poolIdx: null,
        ));
      }

      final poolOnlyTeams = <({
        String ad,
        String kulup,
        String antrenor,
        String sporcular,
        String? kura,
        bool inPool,
        int? poolIdx,
      })>[];

      for (int i = 0; i < _drawPool.length; i++) {
        final item = _drawPool[i];
        final ad = (item['ad'] ?? '').trim();
        if (ad.isEmpty) continue;
        poolOnlyTeams.add((
          ad: ad,
          kulup: (item['kulup'] ?? '').trim(),
          antrenor: (item['antrenor'] ?? '').trim(),
          sporcular: (item['sporcular'] ?? '').trim(),
          kura: null,
          inPool: true,
          poolIdx: i,
        ));
      }

      final allTeams = [...placedTeams, ...poolOnlyTeams];
      final poolOnlyCount = poolOnlyTeams.length;
      final placedCount = placedTeams.length;
      const accent = Color(0xFF00ACC1);

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => setState(() => _showPoolPanel = !_showPoolPanel),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.school_rounded, size: 20, color: accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Takım Havuzu (${allTeams.length} Takım)',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                      Text(
                        'Gruplarda: $placedCount • Kura Bekleyen: $poolOnlyCount',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (allTeams.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            side: BorderSide(color: Colors.redAccent.withOpacity(0.55)),
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            minimumSize: const Size(0, 30),
                          ),
                          onPressed: _confirmClearPool,
                          icon: const Icon(Icons.cleaning_services_rounded, size: 15),
                          label: const Text(
                            'Havuzu Temizle',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                      const SizedBox(width: 6),
                      Icon(
                        _showPoolPanel
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showPoolPanel) ...[
                const Divider(height: 1),
                if (allTeams.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Henüz takım eklenmedi. "Takım Ekle" ile havuza takım ekleyebilirsiniz.',
                      style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 205),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      itemCount: allTeams.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 5),
                      itemBuilder: (ctx, idx) {
                        final tm = allTeams[idx];
                        final poolIdx = tm.poolIdx ?? -1;

                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 28,
                                child: Text(
                                  '${idx + 1}.',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      tm.ad,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (tm.sporcular.isNotEmpty)
                                      Text(
                                        'Sporcular: ${tm.sporcular}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: cs.onSurfaceVariant,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              if (tm.antrenor.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '(${tm.antrenor})',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: cs.onSurfaceVariant,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              const SizedBox(width: 8),
                              if (tm.inPool)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: accent.withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    'Havuzda',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF00838F),
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.teal.withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    tm.kura ?? '',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.teal.shade800,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 4),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                                padding: EdgeInsets.zero,
                                tooltip: 'Takımı Düzenle',
                                icon: Icon(Icons.edit_outlined, size: 16, color: cs.primary),
                                onPressed: () {
                                  if (tm.inPool && poolIdx >= 0) {
                                    _editPoolTeamDialog(poolIdx);
                                  } else if (tm.kura != null) {
                                    _openAddOrEditTeamDialog(initialCode: tm.kura);
                                  }
                                },
                              ),
                              if (tm.inPool && poolIdx >= 0) ...[
                                const SizedBox(width: 2),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Havuzdan Çıkar',
                                  icon: const Icon(Icons.close_rounded, size: 16, color: Colors.redAccent),
                                  onPressed: () => _confirmRemovePoolItemAt(poolIdx),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ],
          ),
        ),
      );
    }

    final allPlayers = _allIlPlayers();
    final poolOnlyCount = _drawPool.length;
    final placedCount = allPlayers.where((p) => !p.inPool).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => setState(() => _showPoolPanel = !_showPoolPanel),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Icon(Icons.people_alt_rounded, size: 20, color: cs.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sporcu Havuzu (${allPlayers.length} Sporcu)',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                    Text(
                      'Gruplarda: $placedCount • Kura Bekleyen: $poolOnlyCount',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (allPlayers.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          side: BorderSide(color: Colors.redAccent.withOpacity(0.55)),
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: const Size(0, 30),
                        ),
                        onPressed: _confirmClearPool,
                        icon: const Icon(Icons.cleaning_services_rounded, size: 15),
                        label: const Text(
                          'Havuzu Temizle',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                    const SizedBox(width: 6),
                    Icon(
                      _showPoolPanel
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                    ),
                  ],
                ),
              ),
            ),
            if (_showPoolPanel) ...[
              const Divider(height: 1),
              if (allPlayers.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'Henüz sporcu eklenmedi. "Sporcu Ekle" veya "Toplu Sporcu Ekle" ile havuza sporcu ekleyebilirsiniz.',
                    style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 195),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: allPlayers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 5),
                    itemBuilder: (ctx, idx) {
                      final p = allPlayers[idx];
                      final key =
                          '${p.ad.toUpperCase()}||${p.kulup.toUpperCase()}';
                      final seedVal = _savedSeedAssignments[key];
                      final poolIdx = p.poolIdx ?? -1;

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Text(
                                '${idx + 1}.',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                p.ad,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (p.kulup.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                p.kulup,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            if (p.antrenor.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                '(${p.antrenor})',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: cs.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(width: 8),
                            if (seedVal == 1)
                              Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withOpacity(0.24),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.amber.shade700),
                                ),
                                child: Text(
                                  'Seri 1',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber.shade900,
                                  ),
                                ),
                              )
                            else if (seedVal == 2)
                              Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.blueGrey.withOpacity(0.20),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.blueGrey.shade600),
                                ),
                                child: Text(
                                  'Seri 2',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blueGrey.shade800,
                                  ),
                                ),
                              ),
                            if (p.inPool)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: cs.primary.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Havuzda',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: cs.primary,
                                  ),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.teal.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  p.kura ?? '',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal.shade800,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 4),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                              padding: EdgeInsets.zero,
                              tooltip: 'Sporcuyu Düzenle',
                              icon: Icon(Icons.edit_outlined, size: 16, color: cs.primary),
                              onPressed: () {
                                if (p.inPool && poolIdx >= 0) {
                                  _editPoolPlayerDialog(poolIdx);
                                } else if (p.kura != null) {
                                  final slot = t.players.cast<PlayerEntry?>().firstWhere(
                                        (e) => e?.kura == p.kura,
                                        orElse: () => null,
                                      );
                                  if (slot != null) {
                                    _editIndividualPlayer(slot);
                                  }
                                }
                              },
                            ),
                            if (p.inPool && poolIdx >= 0) ...[
                              const SizedBox(width: 2),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                                padding: EdgeInsets.zero,
                                tooltip: 'Havuzdan Çıkar',
                                icon: const Icon(Icons.close_rounded, size: 16, color: Colors.redAccent),
                                onPressed: () => _confirmRemovePoolItemAt(poolIdx),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerSlotItem(
    BuildContext context,
    Tournament t,
    ColorScheme cs,
    PlayerEntry slot,
  ) {
    if (!_isSchoolMode) {
      final hasName = slot.ad.trim().isNotEmpty;
      final slotKey =
          '${slot.ad.trim().toUpperCase()}||${slot.kulup.trim().toUpperCase()}';
      final assignedSeed = hasName ? _savedSeedAssignments[slotKey] : null;
      final isSeed1 = assignedSeed == 1 ||
          (_savedSeedAssignments.isEmpty && t.useSeeds && hasName && slot.kura == 'A1');
      final isSeed2 = assignedSeed == 2 ||
          (_savedSeedAssignments.isEmpty &&
              t.useSeeds &&
              hasName &&
              slot.kura == (t.nGroups >= 2 ? 'B1' : 'A2'));
      return Card(
        margin: const EdgeInsets.only(top: 6),
        elevation: 0,
        color: cs.surfaceContainerHighest.withOpacity(0.32),
        child: ListTile(
          leading: CircleAvatar(
            child: Text(
              slot.kura,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  hasName ? slot.ad : 'Boş Kura Sırası',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: hasName ? null : cs.onSurfaceVariant,
                  ),
                ),
              ),
              if (isSeed1)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.22),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade700),
                  ),
                  child: Text(
                    '1. Seri Başı',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade900,
                    ),
                  ),
                )
              else if (isSeed2)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blueGrey.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blueGrey.shade600),
                  ),
                  child: Text(
                    '2. Seri Başı',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey.shade800,
                    ),
                  ),
                ),
            ],
          ),
          subtitle: Text(
            [
              if (slot.kulup.trim().isNotEmpty) 'Kulüp: ${slot.kulup.trim()}',
              if (slot.antrenor.trim().isNotEmpty) 'Antrenör: ${slot.antrenor.trim()}',
            ].join(' • ').isEmpty
                ? 'Düzenlemek için sağdaki kalem simgesine tıklayın'
                : [
                    if (slot.kulup.trim().isNotEmpty) 'Kulüp: ${slot.kulup.trim()}',
                    if (slot.antrenor.trim().isNotEmpty) 'Antrenör: ${slot.antrenor.trim()}',
                  ].join(' • '),
          ),
          trailing: IconButton(
            tooltip: 'Sporcu Düzenle',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _editIndividualPlayer(slot),
          ),
        ),
      );
    }

    final roster = SchoolSportsStore.rosterFor(
      category: _storeCat,
      teamCode: slot.kura,
    );
    final schoolTitle = roster.schoolName.trim().isNotEmpty
        ? roster.schoolName.trim()
        : slot.ad.trim();
    final activePlayers = roster.activePlayers;
    final coachStr = roster.coachName.trim().isNotEmpty
        ? roster.coachName.trim()
        : slot.antrenor.trim();
    final hasTeam = schoolTitle.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(top: 8),
      elevation: 0,
      color: cs.surfaceContainerHighest.withOpacity(0.32),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: hasTeam
                  ? const Color(0xFF00ACC1).withOpacity(0.16)
                  : cs.surfaceContainerHigh,
              foregroundColor: hasTeam
                  ? const Color(0xFF00838F)
                  : cs.onSurfaceVariant,
              child: Text(
                slot.kura,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasTeam ? schoolTitle : 'Okul Takımı Tanımlanmadı (${slot.kura})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: hasTeam ? null : cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Sporcular (${activePlayers.length}/8): ${activePlayers.isEmpty ? 'Henüz eklenmedi' : activePlayers.join(', ')}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  if (coachStr.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      'Antrenör / İdareci: $coachStr',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _openAddOrEditTeamDialog(initialCode: slot.kura),
              icon: Icon(
                hasTeam ? Icons.edit_outlined : Icons.person_add_alt_1_outlined,
                size: 18,
              ),
              label: Text(hasTeam ? 'Düzenle' : 'Takım / Kadro Gir'),
            ),
            if (hasTeam) ...[
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Takımı Temizle',
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: () => _confirmClearTeam(slot.kura),
              ),
            ],
          ],
        ),
      ),
    );
  }
}


class _SchoolTeamEditDialog extends StatefulWidget {
  final Tournament tournament;
  final TournamentMode mode;
  final String? initialCode;
  final String targetCode;

  const _SchoolTeamEditDialog({
    required this.tournament,
    required this.mode,
    required this.initialCode,
    required this.targetCode,
  });

  @override
  State<_SchoolTeamEditDialog> createState() => _SchoolTeamEditDialogState();
}

class _SchoolTeamEditDialogState extends State<_SchoolTeamEditDialog> {
  late String _selectedSlot;
  late final TextEditingController _schoolCtrl;
  late final FocusNode _schoolFocus;
  late final List<TextEditingController> _playerCtrls;
  late final List<FocusNode> _playerFocuses;
  late final List<TextEditingController> _coachCtrls;
  late final List<FocusNode> _coachFocuses;

  @override
  void initState() {
    super.initState();
    _selectedSlot = widget.targetCode;
    _schoolCtrl = TextEditingController();
    _schoolFocus = FocusNode();
    _playerCtrls = List.generate(8, (_) => TextEditingController());
    _playerFocuses = List.generate(8, (_) => FocusNode());
    _coachCtrls = List.generate(2, (_) => TextEditingController());
    _coachFocuses = List.generate(2, (_) => FocusNode());
    _loadSlot(_selectedSlot, notify: false);
  }

  void _loadSlot(String nextCode, {bool notify = true}) {
    final r = SchoolSportsStore.rosterFor(
      category: widget.mode.storeKey(widget.tournament.category),
      teamCode: nextCode,
    );
    final sl = widget.tournament.players.cast<PlayerEntry?>().firstWhere(
          (p) => p?.kura == nextCode,
          orElse: () => null,
        );

    void applyValues() {
      _selectedSlot = nextCode;
      _schoolCtrl.text = r.schoolName.trim().isNotEmpty ? r.schoolName : (sl?.ad ?? '');
      for (int i = 0; i < 8; i++) {
        _playerCtrls[i].text = i < r.players.length ? r.players[i] : '';
      }
      for (int i = 0; i < 2; i++) {
        _coachCtrls[i].text = i < r.coaches.length
            ? r.coaches[i]
            : (i == 0 ? (sl?.antrenor ?? '') : '');
      }
    }

    if (notify) {
      setState(applyValues);
    } else {
      applyValues();
    }
  }

  bool _submitting = false;

  void _submit({bool defer = false}) {
    if (_submitting) return;
    _submitting = true;
    final roster = SchoolTeamRoster(
      teamCode: _selectedSlot,
      schoolName: trUpper(_schoolCtrl.text.trim()),
      players: [for (final c in _playerCtrls) trUpper(c.text.trim())],
      coaches: [for (final c in _coachCtrls) trUpper(c.text.trim())],
    );
    void doPop() {
      if (mounted) {
        Navigator.of(context).pop((slot: _selectedSlot, roster: roster));
      }
    }
    if (defer) {
      WidgetsBinding.instance.addPostFrameCallback((_) => doPop());
    } else {
      doPop();
    }
  }

  @override
  void dispose() {
    _schoolCtrl.dispose();
    _schoolFocus.dispose();
    for (final c in _playerCtrls) {
      c.dispose();
    }
    for (final f in _playerFocuses) {
      f.dispose();
    }
    for (final c in _coachCtrls) {
      c.dispose();
    }
    for (final f in _coachFocuses) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          const Icon(Icons.school_rounded, color: Color(0xFF1976D2)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.initialCode == null
                  ? 'Takım Ekle'
                  : '$_selectedSlot — Takım ve Kadro',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                value: _selectedSlot,
                decoration: const InputDecoration(
                  labelText: 'Kura / Grup Sırası',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final p in widget.tournament.players)
                    DropdownMenuItem<String>(
                      value: p.kura,
                      child: Text(
                        p.ad.trim().isEmpty
                            ? '${p.kura} (Boş)'
                            : '${p.kura} — ${p.ad.trim()}',
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) _loadSlot(v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                controller: _schoolCtrl,
                focusNode: _schoolFocus,
                autofocus: true,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _playerFocuses[0].requestFocus(),
                decoration: const InputDecoration(
                  labelText: 'Takım / Okul Adı ve İli (örn. TOPHANE MTAL)',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Takım Sporcuları (En Fazla 8 Sporcu)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              for (int row = 0; row < 4; row++) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        inputFormatters: [TrUpperCaseFormatter()],
                        controller: _playerCtrls[row * 2],
                        focusNode: _playerFocuses[row * 2],
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _playerFocuses[row * 2 + 1].requestFocus(),
                        decoration: InputDecoration(
                          labelText: '${row * 2 + 1}. Sporcu',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        inputFormatters: [TrUpperCaseFormatter()],
                        controller: _playerCtrls[row * 2 + 1],
                        focusNode: _playerFocuses[row * 2 + 1],
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) {
                          final nextIdx = row * 2 + 2;
                          if (nextIdx < 8) {
                            _playerFocuses[nextIdx].requestFocus();
                          } else {
                            _coachFocuses[0].requestFocus();
                          }
                        },
                        decoration: InputDecoration(
                          labelText: '${row * 2 + 2}. Sporcu',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 4),
              const Text(
                'Antrenör / İdareci Bilgileri',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      inputFormatters: [TrUpperCaseFormatter()],
                      controller: _coachCtrls[0],
                      focusNode: _coachFocuses[0],
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _coachFocuses[1].requestFocus(),
                      decoration: const InputDecoration(
                        labelText: '1. Antrenör / İdareci',
                        prefixIcon: Icon(Icons.sports_outlined),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      inputFormatters: [TrUpperCaseFormatter()],
                      controller: _coachCtrls[1],
                      focusNode: _coachFocuses[1],
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(defer: true),
                      decoration: const InputDecoration(
                        labelText: '2. Antrenör / İdareci',
                        prefixIcon: Icon(Icons.badge_outlined),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('İptal'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.check),
          label: const Text('Takımı Kaydet'),
        ),
      ],
    );
  }
}