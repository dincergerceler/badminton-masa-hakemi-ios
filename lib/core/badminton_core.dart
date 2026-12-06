import 'dart:convert';
import 'dart:math';

const int kMinGroups = 1;
const int kMaxGroups = 16;
const int kMinSize = 2;
const int kMaxSize = 8;

const List<String> kGroups = <String>[
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H',
  'I', 'J', 'K', 'L', 'M', 'N', 'O', 'P',
];

const List<String> kCategories = <String>[
  'TEK ERKEKLER',
  'TEK KIZLAR',
  'ÇİFT ERKEKLER',
  'ÇİFT KIZLAR',
  'KARIŞIK ÇİFTLER',
];

const List<String> kHakemTurleri = <String>[
  'ULUSAL HAKEM',
  'İL HAKEMİ',
  'ADAY HAKEM',
];

const Map<String, String> kStageNames = <String, String>{
  'G': 'Grup',
  'R32': 'Son 32',
  'R16': 'Son 16',
  'QF': 'Çeyrek Final',
  'SF': 'Yarı Final',
  'F': 'Final',
  'B34': '3./4.lük',
};

String trUpper(String s) {
  return s
      .replaceAll('i', 'İ')
      .replaceAll('ı', 'I')
      .replaceAll('ğ', 'Ğ')
      .replaceAll('ü', 'Ü')
      .replaceAll('ş', 'Ş')
      .replaceAll('ö', 'Ö')
      .replaceAll('ç', 'Ç')
      .toUpperCase();
}

String catSlug(String cat) {
  return cat
      .toLowerCase()
      .replaceAll('ç', 'c')
      .replaceAll('ğ', 'g')
      .replaceAll('ı', 'i')
      .replaceAll('ö', 'o')
      .replaceAll('ş', 's')
      .replaceAll('ü', 'u')
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
}

List<String> splitPair(String name) {
  final parts = name.split(RegExp(r'\s*/\s*|\s+-\s+|\s*&\s*'));
  if (parts.length >= 2) {
    return [parts[0].trim(), parts.sublist(1).join(' / ').trim()];
  }
  return [name.trim()];
}

String joinPair(String raw) {
  final parts = splitPair(raw);
  if (parts.length >= 2 && parts[1].isNotEmpty) {
    return '${trUpper(parts[0].trim())} / ${trUpper(parts[1].trim())}';
  }
  return trUpper(raw.trim());
}

bool tcOk(String tc) {
  final digits = tc.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length != 11) return false;
  if (digits.startsWith('0')) return false;
  final n = digits.split('').map(int.parse).toList();
  final oddSum = n[0] + n[2] + n[4] + n[6] + n[8];
  final evenSum = n[1] + n[3] + n[5] + n[7];
  final d10 = ((oddSum * 7) - evenSum) % 10;
  if (d10 < 0 ? d10 + 10 != n[9] : d10 != n[9]) return false;
  final sum9 = n.sublist(0, 10).reduce((a, b) => a + b);
  return sum9 % 10 == n[10];
}

bool ibanOk(String iban) {
  final clean = iban.replaceAll(RegExp(r'\s+'), '').toUpperCase();
  if (clean.isEmpty) return true;
  if (!clean.startsWith('TR') || clean.length != 26) return false;
  return RegExp(r'^TR[0-9]{24}$').hasMatch(clean);
}

String fmtIban(String iban) {
  final clean = iban.replaceAll(RegExp(r'\s+'), '').toUpperCase();
  final buf = StringBuffer();
  for (int i = 0; i < clean.length; i++) {
    if (i > 0 && i % 4 == 0) buf.write(' ');
    buf.write(clean[i]);
  }
  return buf.toString();
}

bool setFinished(int a, int b) {
  final maxP = max(a, b);
  final minP = min(a, b);
  if (maxP < 21) return false;
  if (maxP == 21 && minP <= 19) return true;
  if (maxP > 21 && maxP < 30 && (maxP - minP) == 2) return true;
  if (maxP == 30 && minP == 29) return true;
  return false;
}

String? matchWinner(List<List<int>> sets) {
  int aW = 0;
  int bW = 0;
  for (final s in sets) {
    if (s.length >= 2 && setFinished(s[0], s[1])) {
      if (s[0] > s[1]) aW++;
      if (s[1] > s[0]) bW++;
    }
  }
  if (aW >= 2) return 'A';
  if (bW >= 2) return 'B';
  return null;
}

String? validateSets(List<List<int>> sets) {
  if (sets.isEmpty) return 'En az bir set skoru girilmelidir.';
  int aW = 0;
  int bW = 0;
  for (int i = 0; i < sets.length; i++) {
    final s = sets[i];
    if (s.length < 2) return '${i + 1}. set skoru eksik.';
    final a = s[0];
    final b = s[1];
    if (a < 0 || b < 0) return '${i + 1}. sette negatif sayı olamaz.';
    if (!setFinished(a, b)) {
      return '${i + 1}. set henüz geçerli bitiş skoruna ulaşmadı (21 sayı / 2 fark, max 30).';
    }
    if (a > b) aW++;
    if (b > a) bW++;
  }
  if (aW < 2 && bW < 2) {
    return 'Maçın galibinin belirlenmesi için en az 2 set kazanılmalıdır.';
  }
  return null;
}

class MatchSlotRef {
  final String kind;
  final String code;

  const MatchSlotRef(this.kind, this.code);

  String label() => code;

  Map<String, dynamic> toJson() => {'kind': kind, 'code': code};

  factory MatchSlotRef.fromJson(Map<String, dynamic> j) => MatchSlotRef(
        (j['kind'] ?? 'SEED').toString(),
        (j['code'] ?? '').toString(),
      );
}

class MatchDef {
  final int no;
  final String stage;
  final String grup;
  final MatchSlotRef a;
  final MatchSlotRef b;

  const MatchDef({
    required this.no,
    required this.stage,
    this.grup = '',
    required this.a,
    required this.b,
  });

  Map<String, dynamic> toJson() => {
        'no': no,
        'stage': stage,
        'grup': grup,
        'a': a.toJson(),
        'b': b.toJson(),
      };

  factory MatchDef.fromJson(Map<String, dynamic> j) => MatchDef(
        no: (j['no'] ?? 0) as int,
        stage: (j['stage'] ?? 'G').toString(),
        grup: (j['grup'] ?? '').toString(),
        a: MatchSlotRef.fromJson(Map<String, dynamic>.from((j['a'] ?? {}) as Map)),
        b: MatchSlotRef.fromJson(Map<String, dynamic>.from((j['b'] ?? {}) as Map)),
      );
}

class MatchResult {
  final List<List<int>> sets;
  final bool bye;
  final String? walkoverWinner;

  MatchResult({
    this.sets = const [],
    this.bye = false,
    this.walkoverWinner,
  });

  String? get winner {
    if (walkoverWinner == 'A' || walkoverWinner == 'B') return walkoverWinner;
    return matchWinner(sets);
  }

  String? get winnerSide => winner;

  String scoreText() {
    if (bye) return 'BAY • Hükmen Galip (21-0, 21-0)';
    if (walkoverWinner != null) return 'Hükmen ($walkoverWinner) • 21-0, 21-0';
    if (sets.isEmpty) return '';
    return sets.map((s) => '${s[0]}-${s[1]}').join(', ');
  }

  Map<String, dynamic> toJson() => {
        'sets': sets,
        'bye': bye,
        'walkoverWinner': walkoverWinner,
      };

  factory MatchResult.fromJson(Map<String, dynamic> j) {
    final rawSets = (j['sets'] as List?) ?? const [];
    final parsedSets = rawSets
        .whereType<List>()
        .map((row) => row.map((v) => (v as num).toInt()).toList())
        .toList();
    return MatchResult(
      sets: parsedSets,
      bye: (j['bye'] ?? false) == true,
      walkoverWinner: j['walkoverWinner']?.toString(),
    );
  }
}

class MatchRecord {
  String kort;
  String hakem;
  String baslangic;
  String bitis;
  List<List<int>> sets;
  bool wo;

  MatchRecord({
    this.kort = '',
    this.hakem = '',
    this.baslangic = '',
    this.bitis = '',
    List<List<int>>? sets,
    this.wo = false,
  }) : sets = sets ?? [];

  Map<String, dynamic> toJson() => {
        'kort': kort,
        'hakem': hakem,
        'baslangic': baslangic,
        'bitis': bitis,
        'sets': sets,
        'wo': wo,
      };

  factory MatchRecord.fromJson(Map<String, dynamic> j) {
    final rawSets = (j['sets'] as List?) ?? const [];
    final parsedSets = rawSets
        .whereType<List>()
        .map((row) => row.map((v) => (v as num).toInt()).toList())
        .toList();
    final rawWo = j['wo'];
    final parsedWo = rawWo is bool
        ? rawWo
        : (rawWo != null && rawWo.toString().isNotEmpty && rawWo.toString().toLowerCase() != 'false');
    return MatchRecord(
      kort: (j['kort'] ?? '').toString(),
      hakem: (j['hakem'] ?? '').toString(),
      baslangic: (j['baslangic'] ?? '').toString(),
      bitis: (j['bitis'] ?? '').toString(),
      sets: parsedSets,
      wo: parsedWo,
    );
  }
}

class RefereeEntry {
  String ad;
  String tur;
  String tc;
  String iban;
  String tel;
  String yol;
  String seans;
  bool gsb;
  bool sec;

  RefereeEntry({
    this.ad = '',
    this.tur = '',
    this.tc = '',
    this.iban = '',
    this.tel = '',
    this.yol = '',
    this.seans = '',
    this.gsb = true,
    this.sec = false,
  });

  Map<String, dynamic> toJson() => {
        'ad': ad,
        'tur': tur,
        'tc': tc,
        'iban': iban,
        'tel': tel,
        'yol': yol,
        'seans': seans,
        'gsb': gsb,
        'sec': sec,
      };

  factory RefereeEntry.fromJson(Map<String, dynamic> j) => RefereeEntry(
        ad: (j['ad'] ?? '').toString(),
        tur: (j['tur'] ?? '').toString(),
        tc: (j['tc'] ?? '').toString(),
        iban: (j['iban'] ?? '').toString(),
        tel: (j['tel'] ?? '').toString(),
        yol: (j['yol'] ?? '').toString(),
        seans: (j['seans'] ?? '').toString(),
        gsb: (j['gsb'] ?? true) == true,
        sec: (j['sec'] ?? false) == true,
      );
}

class PlayerEntry {
  String kura;
  String ad;
  String kulup;
  String antrenor;

  PlayerEntry({
    required this.kura,
    this.ad = '',
    this.kulup = '',
    this.antrenor = '',
  });
}

class GroupRow {
  final String kura;
  final String ad;
  final String kulup;
  final int o;
  final int g;
  final int m;
  final int av;
  final int pa;
  final int puan;

  const GroupRow({
    required this.kura,
    required this.ad,
    required this.kulup,
    required this.o,
    required this.g,
    required this.m,
    required this.av,
    required this.pa,
    required this.puan,
  });
}

class GroupTableResult {
  final bool done;
  final List<GroupRow> rows;

  const GroupTableResult({required this.done, required this.rows});
}

class Tournament {
  String category;
  int nGroups;
  int groupSize;
  bool sharedThirds;
  bool useSeeds;
  Map<String, String> info;
  List<PlayerEntry> players;
  List<MatchDef> fixture;
  Map<int, MatchResult> results;
  Map<int, MatchRecord> matchRecords;
  List<RefereeEntry> hakemler;

  Tournament({
    required this.category,
    this.nGroups = 8,
    this.groupSize = 4,
    this.sharedThirds = true,
    this.useSeeds = false,
    Map<String, String>? info,
    List<PlayerEntry>? players,
    List<MatchDef>? fixture,
    Map<int, MatchResult>? results,
    Map<int, MatchRecord>? matchRecords,
    List<RefereeEntry>? hakemler,
  })  : info = info ??
            {
              'kapsam': 'TÜRKİYE BADMİNTON FEDERASYONU',
              'ad': '',
              'tarih': '',
              'yer': '',
              'bashakem': '',
            },
        players = players ?? [],
        fixture = fixture ?? [],
        results = results ?? {},
        matchRecords = matchRecords ?? {},
        hakemler = hakemler ?? [] {
    _ensureSlots();
    if (this.fixture.isEmpty) {
      rebuildFixture(clearResults: false);
    }
  }

  bool get isDoubles =>
      category.startsWith('ÇİFT') || category.startsWith('KARIŞIK');

  bool get isLeague => nGroups == 1;

  int get seedSlots => isLeague ? 0 : nGroups;

  List<String> get groups {
    final clamped = nGroups.clamp(kMinGroups, kMaxGroups);
    return kGroups.sublist(0, clamped);
  }

  bool isBay(String kuraCode) {
    final p = players.cast<PlayerEntry?>().firstWhere(
          (e) => e?.kura == kuraCode,
          orElse: () => null,
        );
    final name = (p?.ad ?? '').trim().toUpperCase();
    return name == 'BAY' || name == 'BYE';
  }

  bool isSlotEmptyOrBay(String kuraCode) {
    final p = players.cast<PlayerEntry?>().firstWhere(
          (e) => e?.kura == kuraCode,
          orElse: () => null,
        );
    final name = (p?.ad ?? '').trim().toUpperCase();
    return name.isEmpty || name == 'BAY' || name == 'BYE';
  }

  /// Grup maclarinda bir taraf gercek sporcu, diger taraf bos veya BAY/BYE ise
  /// gercek sporcuyu otomatik olarak BAY / Hukmen Galip (21-0, 21-0) sayar ve puanini isler.
  void applyAutoByes() {
    for (final m in fixture) {
      if (m.stage != 'G') continue;
      final aEmpty = isSlotEmptyOrBay(m.a.code);
      final bEmpty = isSlotEmptyOrBay(m.b.code);
      final existing = results[m.no];

      if (aEmpty != bEmpty) {
        final winnerSide = aEmpty ? 'B' : 'A';
        final woSets = winnerSide == 'A'
            ? const [
                [21, 0],
                [21, 0],
              ]
            : const [
                [0, 21],
                [0, 21],
              ];
        if (existing == null || existing.bye) {
          results[m.no] = MatchResult(
            sets: woSets,
            bye: true,
            walkoverWinner: winnerSide,
          );
        }
      } else if (existing != null && existing.bye) {
        // Iki taraf da dolduysa veya ikisi de bossa eski otomatik BAY kaydini temizle
        results.remove(m.no);
      }
    }
  }

  void _ensureSlots() {
    final existing = <String, PlayerEntry>{
      for (final p in players) p.kura: p,
    };
    final ordered = <PlayerEntry>[];
    for (final g in groups) {
      for (int s = 1; s <= groupSize; s++) {
        final code = '$g$s';
        ordered.add(existing[code] ?? PlayerEntry(kura: code));
      }
    }
    players = ordered;
  }

  String structureText() {
    final totalDraw = nGroups * groupSize;
    final groupMatches = fixture.where((m) => m.stage == 'G').length;
    final koMatches = fixture.where((m) => m.stage != 'G').length;
    final unitLabel = category.toUpperCase().contains('TAKIM') ? 'takım' : 'kura';
    if (isLeague) {
      return 'Lig Usulü (Tek Grup) x $groupSize = $totalDraw $unitLabel • $groupMatches maç';
    }
    final koSummary = koMatches > 0 ? ' • Eleme: $koMatches maç' : '';
    return '$nGroups grup x $groupSize = $totalDraw $unitLabel • $groupMatches grup maçı$koSummary';
  }

  void setConfig(
    int newGroups,
    int newSize, {
    bool? newSharedThirds,
    bool clearMatches = true,
  }) {
    final clampedGroups = newGroups.clamp(kMinGroups, kMaxGroups);
    final clampedSize = newSize.clamp(kMinSize, kMaxSize);

    final oldPlayers = Map<String, PlayerEntry>.fromEntries(
      players.map((p) => MapEntry(p.kura, p)),
    );

    nGroups = clampedGroups;
    groupSize = clampedSize;
    if (newSharedThirds != null) {
      sharedThirds = newSharedThirds;
    }

    final updated = <PlayerEntry>[];
    for (final g in groups) {
      for (int s = 1; s <= groupSize; s++) {
        final code = '$g$s';
        final prev = oldPlayers[code];
        updated.add(PlayerEntry(
          kura: code,
          ad: prev?.ad ?? '',
          kulup: prev?.kulup ?? '',
          antrenor: prev?.antrenor ?? '',
        ));
      }
    }
    players = updated;
    rebuildFixture(clearResults: clearMatches);
  }

  /// Havuzdan secilen sporculari ayni kulup grup icinde ve ilk elemede karsilasmayacak sekilde dagitir.
  /// Istege bagli olarak birden fazla Seri Basi 1 ve Seri Basi 2 sporcusunu gruplara dagitir.
  int drawRemainingPlayers(
    List<Map<String, String>> poolEntries, {
    bool keepSeeds = false,
    bool avoidSameClub = true,
    Map<String, String>? seed1,
    Map<String, String>? seed2,
    List<Map<String, String>> seed1List = const [],
    List<Map<String, String>> seed2List = const [],
    int? seed,
  }) {
    final rng = Random(seed ?? DateTime.now().microsecondsSinceEpoch);
    final gList = groups;

    String normKey(String ad, String kulup) =>
        '${ad.trim().toUpperCase()}||${kulup.trim().toUpperCase()}';

    final allSeed1 = <Map<String, String>>[
      if (seed1 != null && (seed1['ad'] ?? '').trim().isNotEmpty) seed1,
      ...seed1List.where((s) => (s['ad'] ?? '').trim().isNotEmpty),
    ];
    final allSeed2 = <Map<String, String>>[
      if (seed2 != null && (seed2['ad'] ?? '').trim().isNotEmpty) seed2,
      ...seed2List.where((s) => (s['ad'] ?? '').trim().isNotEmpty),
    ];

    final seed1Keys = <String>{
      for (final s in allSeed1) normKey(s['ad'] ?? '', s['kulup'] ?? ''),
    };
    final seed2Keys = <String>{
      for (final s in allSeed2) normKey(s['ad'] ?? '', s['kulup'] ?? ''),
    };
    // Ayni kisi hem 1 hem 2 ise 1 onceliklidir
    seed2Keys.removeAll(seed1Keys);

    final consumedKeys = <String>{};

    final lockedSlots = <String>{};
    final lockedKeys = <String>{};
    if (keepSeeds) {
      for (final p in players) {
        if (p.ad.trim().isNotEmpty && !isBay(p.kura)) {
          lockedSlots.add(p.kura);
          lockedKeys.add(normKey(p.ad, p.kulup));
        }
      }
    }

    final entries = <({String ad, String kulup, String antrenor})>[];
    for (final p in players) {
      if (!lockedSlots.contains(p.kura) && p.ad.trim().isNotEmpty) {
        final k = normKey(p.ad, p.kulup);
        if ((seed1Keys.contains(k) || seed2Keys.contains(k)) &&
            consumedKeys.add(k)) {
          continue;
        }
        entries.add((
          ad: p.ad.trim(),
          kulup: p.kulup.trim(),
          antrenor: p.antrenor.trim(),
        ));
      }
    }
    for (final item in poolEntries) {
      final ad = (item['ad'] ?? '').trim();
      if (ad.isEmpty) continue;
      final kulup = (item['kulup'] ?? '').trim();
      final k = normKey(ad, kulup);
      if ((seed1Keys.contains(k) || seed2Keys.contains(k)) &&
          consumedKeys.add(k)) {
        continue;
      }
      entries.add((
        ad: ad,
        kulup: kulup,
        antrenor: (item['antrenor'] ?? '').trim(),
      ));
    }

    final Map<String, List<PlayerEntry>> groupBuckets = {
      for (final g in gList) g: [],
    };
    final Map<String, Map<String, int>> groupClubCounts = {
      for (final g in gList) g: <String, int>{},
    };

    void recordClub(String g, String kulup) {
      final c = kulup.trim().toUpperCase();
      if (c.isNotEmpty) {
        groupClubCounts[g]![c] = (groupClubCounts[g]![c] ?? 0) + 1;
      }
    }

    // Ilk eleme turunda birbirine rakip olabilecek grup komsuluklarini cikar
    final Map<String, Set<String>> koOpponents = {
      for (final g in gList) g: <String>{},
    };
    if (!isLeague) {
      for (final pair in _knockoutPairsForCurrentGroups()) {
        final gHome = pair.home.substring(0, 1);
        final gAway = pair.away.substring(0, 1);
        koOpponents[gHome]?.add(gAway);
        koOpponents[gAway]?.add(gHome);
      }
    }

    int clubCountInGroup(String g, String cUpper) {
      if (cUpper.isEmpty) return 0;
      return groupClubCounts[g]?[cUpper] ?? 0;
    }

    int clubCountInKoOpponents(String g, String cUpper) {
      if (cUpper.isEmpty) return 0;
      int sum = 0;
      for (final og in koOpponents[g] ?? const <String>{}) {
        sum += groupClubCounts[og]?[cUpper] ?? 0;
      }
      return sum;
    }

    int conflicts = 0;

    void placeItem(String ad, String kulup, String antrenor, {bool preferEmptyGroups = false}) {
      final cUpper = kulup.trim().toUpperCase();
      final avail = gList.where((g) => groupBuckets[g]!.length < groupSize).toList();
      if (avail.isEmpty) return;

      avail.shuffle(rng);
      avail.sort((g1, g2) {
        if (preferEmptyGroups) {
          final e1 = groupBuckets[g1]!.isEmpty ? 0 : 1;
          final e2 = groupBuckets[g2]!.isEmpty ? 0 : 1;
          if (e1 != e2) return e1.compareTo(e2);
        }
        if (avoidSameClub && cUpper.isNotEmpty) {
          final inG1 = clubCountInGroup(g1, cUpper);
          final inG2 = clubCountInGroup(g2, cUpper);
          if (inG1 != inG2) return inG1.compareTo(inG2);

          final inKo1 = clubCountInKoOpponents(g1, cUpper);
          final inKo2 = clubCountInKoOpponents(g2, cUpper);
          if (inKo1 != inKo2) return inKo1.compareTo(inKo2);
        }
        return groupBuckets[g1]!.length.compareTo(groupBuckets[g2]!.length);
      });

      final targetGroup = avail.first;
      if (avoidSameClub && cUpper.isNotEmpty) {
        if (clubCountInGroup(targetGroup, cUpper) > 0 ||
            clubCountInKoOpponents(targetGroup, cUpper) > 0) {
          conflicts++;
        }
      }

      groupBuckets[targetGroup]!.add(PlayerEntry(
        kura: '',
        ad: ad.trim(),
        kulup: kulup.trim(),
        antrenor: antrenor.trim(),
      ));
      recordClub(targetGroup, kulup);
    }

    // 1) Kilitli mevcut slotlari yerlestir
    for (final p in players) {
      if (lockedSlots.contains(p.kura)) {
        final g = p.kura.substring(0, 1);
        if (groupBuckets.containsKey(g) && groupBuckets[g]!.length < groupSize) {
          groupBuckets[g]!.add(p);
          recordClub(g, p.kulup);
        }
      }
    }

    // 2) Seri Basi 1 sporcularini once bos gruplarin 1. siralarina dagit
    // (keepSeeds aciksa zaten yerlesmis olan seri baslari yerinde kalir)
    final placedSeedKeys = <String>{...lockedKeys};
    final s1Ordered = List<Map<String, String>>.from(allSeed1)..shuffle(rng);
    for (final s in s1Ordered) {
      final ad = (s['ad'] ?? '').trim();
      final k = normKey(ad, s['kulup'] ?? '');
      if (ad.isEmpty || !placedSeedKeys.add(k)) continue;
      placeItem(ad, s['kulup'] ?? '', s['antrenor'] ?? '', preferEmptyGroups: true);
    }

    // 3) Seri Basi 2 sporcularini kalan gruplara (ayni kulup & ilk eleme koruyarak) dagit
    final s2Ordered = List<Map<String, String>>.from(allSeed2)..shuffle(rng);
    for (final s in s2Ordered) {
      final ad = (s['ad'] ?? '').trim();
      final k = normKey(ad, s['kulup'] ?? '');
      if (ad.isEmpty || !placedSeedKeys.add(k)) continue;
      placeItem(ad, s['kulup'] ?? '', s['antrenor'] ?? '', preferEmptyGroups: true);
    }

    // 4) Kalan sporculari kulup yogunluguna gore sirala ve dagit
    final Map<String, int> clubFreq = {};
    for (final e in entries) {
      final c = e.kulup.toUpperCase();
      if (c.isNotEmpty) clubFreq[c] = (clubFreq[c] ?? 0) + 1;
    }

    final toPlace = List.of(entries)..shuffle(rng);
    toPlace.sort((a, b) {
      final ca = a.kulup.toUpperCase();
      final cb = b.kulup.toUpperCase();
      final fa = ca.isEmpty ? 0 : (clubFreq[ca] ?? 0);
      final fb = cb.isEmpty ? 0 : (clubFreq[cb] ?? 0);
      if (fb != fa) return fb.compareTo(fa);
      return rng.nextInt(3) - 1;
    });

    for (final item in toPlace) {
      placeItem(item.ad, item.kulup, item.antrenor);
    }

    final nextPlayers = <PlayerEntry>[];
    for (final g in gList) {
      final list = groupBuckets[g]!;
      for (int s = 1; s <= groupSize; s++) {
        final code = '$g$s';
        final existing = iOrNull(list, s - 1);
        nextPlayers.add(PlayerEntry(
          kura: code,
          ad: existing?.ad ?? '',
          kulup: existing?.kulup ?? '',
          antrenor: existing?.antrenor ?? '',
        ));
      }
    }
    players = nextPlayers;
    rebuildFixture(clearResults: true);
    return conflicts;
  }

  static PlayerEntry? iOrNull(List<PlayerEntry> list, int index) {
    if (index < 0 || index >= list.length) return null;
    return list[index];
  }

  void clearResult(int matchNo) {
    results.remove(matchNo);
    final rec = matchRecords[matchNo];
    if (rec != null) {
      rec.sets.clear();
      rec.wo = false;
    }
  }

  void setResult(int matchNo, List<List<int>> sets, {bool wo = false}) {
    final rec = matchRecord(matchNo);
    final copied = sets.map((s) => [s[0], s[1]]).toList();
    rec.sets = copied;
    rec.wo = wo;
    String? woWinner;
    if (wo) {
      woWinner = matchWinner(copied);
      if (woWinner == null && copied.isNotEmpty) {
        if (copied.first[0] > copied.first[1]) woWinner = 'A';
        if (copied.first[1] > copied.first[0]) woWinner = 'B';
      }
    }
    results[matchNo] = MatchResult(
      sets: copied,
      bye: false,
      walkoverWinner: woWinner,
    );
  }

  void rebuildFixture({bool clearResults = true}) {
    final savedPlayers = [
      for (final p in players)
        PlayerEntry(
          kura: p.kura,
          ad: p.ad,
          kulup: p.kulup,
          antrenor: p.antrenor,
        ),
    ];
    if (clearResults) {
      results.clear();
      matchRecords.clear();
    }

    final list = <MatchDef>[];
    int nextNo = 1;

    // Tur bazli (Round-Robin) fikstur: ayni anda kortlara verilen maclarda
    // sporcular cakismaz (orn. 4'lu grupta 1. tur A1-A2, A3-A4; B1-B2, B3-B4...)
    final rounds = _roundRobinRounds(groupSize);
    for (final round in rounds) {
      for (final g in groups) {
        for (final pair in round) {
          list.add(MatchDef(
            no: nextNo++,
            stage: 'G',
            grup: g,
            a: MatchSlotRef('SEED', '$g${pair.$1}'),
            b: MatchSlotRef('SEED', '$g${pair.$2}'),
          ));
        }
      }
    }

    if (!isLeague) {
      final koPairs = _knockoutPairsForCurrentGroups();
      if (koPairs.isNotEmpty) {
        final String firstStage;
        if (koPairs.length == 16) {
          firstStage = 'R32';
        } else if (koPairs.length == 8) {
          firstStage = 'R16';
        } else if (koPairs.length == 4) {
          firstStage = 'QF';
        } else if (koPairs.length == 2) {
          firstStage = 'SF';
        } else {
          firstStage = 'F';
        }

        final currentRoundMatchNos = <int>[];
        for (final pair in koPairs) {
          final mNo = nextNo++;
          list.add(MatchDef(
            no: mNo,
            stage: firstStage,
            a: MatchSlotRef('RANK', pair.home),
            b: MatchSlotRef('RANK', pair.away),
          ));
          currentRoundMatchNos.add(mNo);
        }

        var roundNos = currentRoundMatchNos;
        while (roundNos.length > 1) {
          final nextStage = _nextKnockoutStage(roundNos.length);
          final nextRoundNos = <int>[];
          for (int i = 0; i + 1 < roundNos.length; i += 2) {
            final mNo = nextNo++;
            list.add(MatchDef(
              no: mNo,
              stage: nextStage,
              a: MatchSlotRef('W', 'M${roundNos[i]}'),
              b: MatchSlotRef('W', 'M${roundNos[i + 1]}'),
            ));
            nextRoundNos.add(mNo);
          }

          if (roundNos.length == 2 && nextRoundNos.length == 1) {
            final sf1 = roundNos[0];
            final sf2 = roundNos[1];
            if (!sharedThirds) {
              list.add(MatchDef(
                no: nextNo++,
                stage: 'B34',
                a: MatchSlotRef('L', 'M$sf1'),
                b: MatchSlotRef('L', 'M$sf2'),
              ));
            }
          }
          roundNos = nextRoundNos;
        }
      }
    }

    players = savedPlayers;
    _ensureSlots();
    fixture = list;
    applyAutoByes();
  }

  static String _nextKnockoutStage(int currentMatchCount) {
    if (currentMatchCount == 16) return 'R16';
    if (currentMatchCount == 8) return 'QF';
    if (currentMatchCount == 4) return 'SF';
    return 'F';
  }

  /// Verilen grup boyutu [n] icin sporcularin ayni turda cakismayacagi
  /// Round-Robin (Berger) tur eslesmelerini dondurur.
  /// Ornek n=4 -> Tur 1: (1,2), (3,4) | Tur 2: (1,3), (2,4) | Tur 3: (1,4), (2,3)
  static List<List<(int, int)>> _roundRobinRounds(int n) {
    if (n == 4) {
      return const [
        [(1, 2), (3, 4)],
        [(1, 3), (2, 4)],
        [(1, 4), (2, 3)],
      ];
    }
    final isOdd = n.isOdd;
    final total = isOdd ? n + 1 : n;
    final slots = List<int>.generate(total, (i) => i + 1);
    final rounds = <List<(int, int)>>[];

    for (int r = 0; r < total - 1; r++) {
      final roundPairs = <(int, int)>[];
      for (int i = 0; i < total ~/ 2; i++) {
        final p1 = slots[i];
        final p2 = slots[total - 1 - i];
        if (!isOdd || (p1 <= n && p2 <= n)) {
          final a = p1 < p2 ? p1 : p2;
          final b = p1 < p2 ? p2 : p1;
          roundPairs.add((a, b));
        }
      }
      rounds.add(roundPairs);
      // Ilk eleman sabit, kalanlar saat yonunde doner
      final last = slots.removeLast();
      slots.insert(1, last);
    }
    return rounds;
  }

  /// Tum grup sayilari (2..16) icin ilk eleme turu eslesmelerini uretir.
  /// Ornegin 2 grup (A, B) icin: Yari Finalde A1 vs B2 ve B1 vs A2 (ardindan Final ve 3./4.luk veya ortak 3.luk).
  List<({String home, String away})> _knockoutPairsForCurrentGroups() {
    if (nGroups >= 16) {
      return const [
        (home: 'A1', away: 'P2'),
        (home: 'I1', away: 'H2'),
        (home: 'G1', away: 'L2'),
        (home: 'M1', away: 'C2'),
        (home: 'D1', away: 'N2'),
        (home: 'K1', away: 'F2'),
        (home: 'E1', away: 'J2'),
        (home: 'O1', away: 'B2'),
        (home: 'A2', away: 'P1'),
        (home: 'I2', away: 'F1'),
        (home: 'E2', away: 'L1'),
        (home: 'M2', away: 'C1'),
        (home: 'D2', away: 'N1'),
        (home: 'K2', away: 'H1'),
        (home: 'G2', away: 'J1'),
        (home: 'O2', away: 'B1'),
      ];
    }

    if (nGroups >= 8) {
      return const [
        (home: 'A1', away: 'H2'),
        (home: 'G1', away: 'C2'),
        (home: 'D1', away: 'F2'),
        (home: 'E1', away: 'B2'),
        (home: 'A2', away: 'F1'),
        (home: 'E2', away: 'C1'),
        (home: 'D2', away: 'H1'),
        (home: 'G2', away: 'B1'),
      ];
    }

    if (nGroups >= 4) {
      return const [
        (home: 'A1', away: 'B2'),
        (home: 'C1', away: 'D2'),
        (home: 'C2', away: 'D1'),
        (home: 'A2', away: 'B1'),
      ];
    }

    if (nGroups == 3) {
      // A, B, C gruplarindan ilk 2'ser + en iyi iki 3. (8 kisi Ceyrek Final)
      return const [
        (home: 'A1', away: 'C2'),
        (home: 'B1', away: 'A2'),
        (home: 'C1', away: 'B2'),
        (home: 'R3_1', away: 'R3_2'),
      ];
    }

    if (nGroups == 2) {
      // A ve B gruplarindan 1. ve 2.'ler capraz Yari Final oynar: A1 vs B2, B1 vs A2
      return const [
        (home: 'A1', away: 'B2'),
        (home: 'B1', away: 'A2'),
      ];
    }

    return const [];
  }

  Map<String, String> _assignKnockoutSeedsAvoidSameClub(
    List<({String home, String away})> pairs,
  ) {
    final slotCodes = <String>[];
    for (final p in pairs) {
      if (!slotCodes.contains(p.home)) slotCodes.add(p.home);
      if (!slotCodes.contains(p.away)) slotCodes.add(p.away);
    }

    final Map<String, String> clubMap = {
      for (final p in players) p.kura: p.kulup.trim().toUpperCase(),
    };
    String clubOfSeed(String seedCode) => clubMap[seedCode] ?? '';

    final Map<String, int> clubFreq = {};
    for (final s in slotCodes) {
      final c = clubOfSeed(s);
      if (c.isNotEmpty) clubFreq[c] = (clubFreq[c] ?? 0) + 1;
    }

    final rng = Random();
    final orderedSeeds = List<String>.from(slotCodes)..shuffle(rng);
    orderedSeeds.sort((a, b) {
      final ca = clubOfSeed(a);
      final cb = clubOfSeed(b);
      final fa = ca.isEmpty ? 0 : (clubFreq[ca] ?? 0);
      final fb = cb.isEmpty ? 0 : (clubFreq[cb] ?? 0);
      if (fb != fa) return fb.compareTo(fa);
      return rng.nextInt(3) - 1;
    });

    final Map<String, String> placed = {};

    String? opponentOf(String posCode) {
      for (final p in pairs) {
        if (p.home == posCode) return p.away;
        if (p.away == posCode) return p.home;
      }
      return null;
    }

    bool noFirstRoundClubClash(String posCode, String candidateSeed) {
      final candClub = clubOfSeed(candidateSeed);
      if (candClub.isEmpty) return true;
      final oppPos = opponentOf(posCode);
      if (oppPos != null && placed.containsKey(oppPos)) {
        final oppClub = clubOfSeed(placed[oppPos]!);
        if (oppClub == candClub) return false;
      }
      return true;
    }

    bool backtrack(int idx) {
      if (idx == orderedSeeds.length) return true;
      final seedCode = orderedSeeds[idx];
      final availablePos = slotCodes.where((pos) => !placed.containsKey(pos)).toList();
      final safePos = availablePos
          .where((pos) => noFirstRoundClubClash(pos, seedCode))
          .toList()
        ..shuffle(rng);
      final fallbackPos = availablePos
          .where((pos) => !safePos.contains(pos))
          .toList()
        ..shuffle(rng);

      for (final pos in [...safePos, ...fallbackPos]) {
        placed[pos] = seedCode;
        if (backtrack(idx + 1)) return true;
        placed.remove(pos);
      }
      return false;
    }

    backtrack(0);
    return placed;
  }

  PlayerEntry? _playerByCode(String? code) {
    if (code == null) return null;
    return players.cast<PlayerEntry?>().firstWhere(
          (p) => p?.kura == code,
          orElse: () => null,
        );
  }

  String nameOf(String? kuraCode) {
    if (kuraCode == null) return '';
    return _playerByCode(kuraCode)?.ad ?? kuraCode;
  }

  String clubOf(String? kuraCode) {
    if (kuraCode == null) return '';
    return _playerByCode(kuraCode)?.kulup ?? '';
  }

  String? resolve(MatchSlotRef ref) {
    if (ref.kind == 'SEED') {
      return ref.code;
    }
    if (ref.kind == 'RANK') {
      if (ref.code == 'R3_1' || ref.code == 'R3_2') {
        final slotIdx = ref.code == 'R3_1' ? 0 : 1;
        final allDone = groups.every((g) => groupTable(g).done);
        if (!allDone) return null;
        final thirds = <GroupRow>[];
        for (final g in groups) {
          final rows = groupTable(g).rows;
          if (rows.length >= 3 && !isSlotEmptyOrBay(rows[2].kura)) {
            thirds.add(rows[2]);
          }
        }
        thirds.sort((a, b) {
          final pCmp = b.puan.compareTo(a.puan);
          if (pCmp != 0) return pCmp;
          final sCmp = b.av.compareTo(a.av);
          if (sCmp != 0) return sCmp;
          return b.pa.compareTo(a.pa);
        });
        if (slotIdx < thirds.length) {
          return thirds[slotIdx].kura;
        }
        return null;
      }
      if (ref.code.length >= 2) {
        final g = ref.code.substring(0, 1);
        final rankIdx = (int.tryParse(ref.code.substring(1)) ?? 1) - 1;
        final tbl = groupTable(g);
        if (tbl.done && rankIdx >= 0 && rankIdx < tbl.rows.length) {
          return tbl.rows[rankIdx].kura;
        }
      }
      return null;
    }
    if (ref.kind == 'W' || ref.kind == 'L') {
      final mNum = int.tryParse(ref.code.replaceAll(RegExp(r'[^0-9]'), ''));
      if (mNum == null) return ref.code;
      final res = results[mNum];
      final mDef = fixture.where((m) => m.no == mNum).cast<MatchDef?>().firstWhere((_) => true, orElse: () => null);
      if (res == null || mDef == null) return '${ref.kind}#$mNum';
      final winSide = res.winner;
      if (winSide == null) return '${ref.kind}#$mNum';
      final chosenRef = ref.kind == 'W'
          ? (winSide == 'A' ? mDef.a : mDef.b)
          : (winSide == 'A' ? mDef.b : mDef.a);
      return resolve(chosenRef);
    }
    return ref.code;
  }

  String displaySide(MatchSlotRef ref) {
    final code = resolve(ref);
    if (code == null) return ref.label();
    final pName = _playerByCode(code)?.ad;
    if (pName != null && pName.trim().isNotEmpty) {
      return '$code — $pName';
    }
    if (ref.kind == 'SEED' && isSlotEmptyOrBay(code)) {
      return '$code — BAY';
    }
    return code;
  }

  MatchResult? resultOf(int matchNo) => results[matchNo];

  MatchRecord matchRecord(int matchNo) {
    return matchRecords.putIfAbsent(matchNo, () => MatchRecord());
  }

  GroupTableResult groupTable(String groupLetter) {
    final codes = [
      for (int s = 1; s <= groupSize; s++) '$groupLetter$s',
    ];

    final Map<String, int> played = {for (final c in codes) c: 0};
    final Map<String, int> won = {for (final c in codes) c: 0};
    final Map<String, int> lost = {for (final c in codes) c: 0};
    final Map<String, int> setsWon = {for (final c in codes) c: 0};
    final Map<String, int> setsLost = {for (final c in codes) c: 0};
    final Map<String, int> ptsWon = {for (final c in codes) c: 0};
    final Map<String, int> ptsLost = {for (final c in codes) c: 0};
    final Map<String, int> points = {for (final c in codes) c: 0};

    final groupMatches = fixture.where((m) {
      if (m.stage != 'G') return false;
      return codes.contains(m.a.code) && codes.contains(m.b.code);
    }).toList();

    bool hasRealMatch = false;
    bool allDone = true;

    for (final m in groupMatches) {
      final aCode = m.a.code;
      final bCode = m.b.code;
      final aReal = !isSlotEmptyOrBay(aCode);
      final bReal = !isSlotEmptyOrBay(bCode);
      if (!aReal && !bReal) {
        // Iki taraf da bossa bu mac oynanmayacak
        continue;
      }
      hasRealMatch = true;
      final res = results[m.no];
      final wSide = res?.winner;
      if (res == null || wSide == null) {
        allDone = false;
        continue;
      }

      played[aCode] = (played[aCode] ?? 0) + 1;
      played[bCode] = (played[bCode] ?? 0) + 1;

      if (wSide == 'A') {
        won[aCode] = (won[aCode] ?? 0) + 1;
        lost[bCode] = (lost[bCode] ?? 0) + 1;
        points[aCode] = (points[aCode] ?? 0) + 2;
        if (!res.bye && bReal) {
          points[bCode] = (points[bCode] ?? 0) + 1;
        }
      } else {
        won[bCode] = (won[bCode] ?? 0) + 1;
        lost[aCode] = (lost[aCode] ?? 0) + 1;
        points[bCode] = (points[bCode] ?? 0) + 2;
        if (!res.bye && aReal) {
          points[aCode] = (points[aCode] ?? 0) + 1;
        }
      }

      for (final s in res.sets) {
        if (s.length >= 2) {
          ptsWon[aCode] = (ptsWon[aCode] ?? 0) + s[0];
          ptsLost[aCode] = (ptsLost[aCode] ?? 0) + s[1];
          ptsWon[bCode] = (ptsWon[bCode] ?? 0) + s[1];
          ptsLost[bCode] = (ptsLost[bCode] ?? 0) + s[0];
          if (s[0] > s[1]) {
            setsWon[aCode] = (setsWon[aCode] ?? 0) + 1;
            setsLost[bCode] = (setsLost[bCode] ?? 0) + 1;
          } else if (s[1] > s[0]) {
            setsWon[bCode] = (setsWon[bCode] ?? 0) + 1;
            setsLost[aCode] = (setsLost[aCode] ?? 0) + 1;
          }
        }
      }
    }

    final sortedCodes = List<String>.from(codes)
      ..sort((a, b) {
        final aBay = isSlotEmptyOrBay(a);
        final bBay = isSlotEmptyOrBay(b);
        if (aBay != bBay) return aBay ? 1 : -1;
        final pCmp = (points[b] ?? 0).compareTo(points[a] ?? 0);
        if (pCmp != 0) return pCmp;
        final setAvA = (setsWon[a] ?? 0) - (setsLost[a] ?? 0);
        final setAvB = (setsWon[b] ?? 0) - (setsLost[b] ?? 0);
        final sCmp = setAvB.compareTo(setAvA);
        if (sCmp != 0) return sCmp;
        final ptAvA = (ptsWon[a] ?? 0) - (ptsLost[a] ?? 0);
        final ptAvB = (ptsWon[b] ?? 0) - (ptsLost[b] ?? 0);
        return ptAvB.compareTo(ptAvA);
      });

    final rows = sortedCodes.map((c) {
      final pe = _playerByCode(c);
      final isBayRow = isSlotEmptyOrBay(c);
      return GroupRow(
        kura: c,
        ad: isBayRow ? 'BAY' : (pe?.ad ?? ''),
        kulup: isBayRow ? '' : (pe?.kulup ?? ''),
        o: played[c] ?? 0,
        g: won[c] ?? 0,
        m: lost[c] ?? 0,
        av: (setsWon[c] ?? 0) - (setsLost[c] ?? 0),
        pa: (ptsWon[c] ?? 0) - (ptsLost[c] ?? 0),
        puan: isBayRow ? 0 : (points[c] ?? 0),
      );
    }).toList();

    return GroupTableResult(done: hasRealMatch && allDone, rows: rows);
  }

  List<String?> finalRanking() {
    if (isLeague) {
      final rows = groupTable(groups.first).rows;
      return [
        for (int i = 0; i < 4; i++) i < rows.length ? rows[i].kura : null,
      ];
    }

    final out = <String?>[null, null, null, null];
    final finalMatch = fixture.where((m) => m.stage == 'F').cast<MatchDef?>().firstWhere((_) => true, orElse: () => null);
    if (finalMatch != null) {
      final fRes = results[finalMatch.no];
      final wSide = fRes?.winner;
      if (wSide != null) {
        out[0] = resolve(wSide == 'A' ? finalMatch.a : finalMatch.b);
        out[1] = resolve(wSide == 'A' ? finalMatch.b : finalMatch.a);
      }
    }

    final sfMatches = fixture.where((m) => m.stage == 'SF').toList();
    if (sharedThirds) {
      int idx = 2;
      for (final sf in sfMatches) {
        final r = results[sf.no];
        final w = r?.winner;
        if (w != null && idx < 4) {
          out[idx++] = resolve(w == 'A' ? sf.b : sf.a);
        }
      }
    } else {
      final b34 = fixture.where((m) => m.stage == 'B34').cast<MatchDef?>().firstWhere((_) => true, orElse: () => null);
      if (b34 != null) {
        final r = results[b34.no];
        final w = r?.winner;
        if (w != null) {
          out[2] = resolve(w == 'A' ? b34.a : b34.b);
          out[3] = resolve(w == 'A' ? b34.b : b34.a);
        }
      }
    }

    return out;
  }

  Map<String, dynamic> toJson() => {
        'category': category,
        'nGroups': nGroups,
        'groupSize': groupSize,
        'sharedThirds': sharedThirds,
        'useSeeds': useSeeds,
        'info': info,
        'players': {
          for (final p in players)
            p.kura: {
              'ad': p.ad,
              'kulup': p.kulup,
              'antrenor': p.antrenor,
            },
        },
        'fixture': fixture.map((m) => m.toJson()).toList(),
        'results': {
          for (final e in results.entries) e.key.toString(): e.value.toJson(),
        },
        'matchRecords': {
          for (final e in matchRecords.entries) e.key.toString(): e.value.toJson(),
        },
        'hakemler': hakemler.map((h) => h.toJson()).toList(),
      };

  factory Tournament.fromJson(Map<String, dynamic> j, {String? fallbackCategory}) {
    final cat = (j['category'] ?? fallbackCategory ?? kCategories.first).toString();
    final nG = ((j['nGroups'] ?? 8) as num).toInt().clamp(kMinGroups, kMaxGroups);
    final gS = ((j['groupSize'] ?? 4) as num).toInt().clamp(kMinSize, kMaxSize);
    final sThirds = (j['sharedThirds'] ?? true) == true;
    final uSeeds = (j['useSeeds'] ?? false) == true;

    final rawInfo = (j['info'] as Map?) ?? const {};
    final infoMap = <String, String>{
      'kapsam': 'TÜRKİYE BADMİNTON FEDERASYONU',
      for (final entry in rawInfo.entries)
        entry.key.toString(): (entry.value ?? '').toString(),
    };
    if ((infoMap['kapsam'] ?? '').trim().isEmpty) {
      infoMap['kapsam'] = 'TÜRKİYE BADMİNTON FEDERASYONU';
    }

    final playerList = <PlayerEntry>[];
    final rawPlayers = j['players'];
    if (rawPlayers is Map) {
      rawPlayers.forEach((k, v) {
        final code = k.toString();
        if (v is Map) {
          playerList.add(PlayerEntry(
            kura: code,
            ad: (v['ad'] ?? '').toString(),
            kulup: (v['kulup'] ?? '').toString(),
            antrenor: (v['antrenor'] ?? '').toString(),
          ));
        } else {
          playerList.add(PlayerEntry(kura: code, ad: (v ?? '').toString()));
        }
      });
    } else if (rawPlayers is List) {
      for (final item in rawPlayers) {
        if (item is Map) {
          playerList.add(PlayerEntry(
            kura: (item['kura'] ?? '').toString(),
            ad: (item['ad'] ?? '').toString(),
            kulup: (item['kulup'] ?? '').toString(),
            antrenor: (item['antrenor'] ?? '').toString(),
          ));
        }
      }
    }

    final rawFixture = (j['fixture'] as List?) ?? const [];
    final loadedFixList = rawFixture
        .whereType<Map>()
        .map((m) => MatchDef.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    final rawResults = (j['results'] as Map?) ?? const {};
    final resMap = <int, MatchResult>{};
    for (final entry in rawResults.entries) {
      final k = int.tryParse(entry.key.toString());
      if (k != null && entry.value is Map) {
        resMap[k] = MatchResult.fromJson(Map<String, dynamic>.from(entry.value as Map));
      }
    }

    final rawRecords = (j['matchRecords'] as Map?) ?? const {};
    final recMap = <int, MatchRecord>{};
    for (final entry in rawRecords.entries) {
      final k = int.tryParse(entry.key.toString());
      if (k != null && entry.value is Map) {
        recMap[k] = MatchRecord.fromJson(Map<String, dynamic>.from(entry.value as Map));
      }
    }

    final rawReferees = (j['hakemler'] as List?) ?? const [];
    final refList = rawReferees
        .whereType<Map>()
        .map((r) => RefereeEntry.fromJson(Map<String, dynamic>.from(r)))
        .toList();

    final tournament = Tournament(
      category: cat,
      nGroups: nG,
      groupSize: gS,
      sharedThirds: sThirds,
      useSeeds: uSeeds,
      info: infoMap,
      players: playerList,
      fixture: loadedFixList,
      results: resMap,
      matchRecords: recMap,
      hakemler: refList,
    );

    // Kayitli fikstur mevcut grup/eleme kurallariyla uyusmuyorsa (ornegin onceki kayitlardan kalan
    // hatali Son 16 siralamasi varsa), kullanicinin manuel grup boyutu degistirmesine gerek kalmadan
    // kanonik fiksturu yeniden kurar.
    final canonicalProbe = Tournament(
      category: cat,
      nGroups: nG,
      groupSize: gS,
      sharedThirds: sThirds,
      useSeeds: uSeeds,
    );
    final expectedFix = canonicalProbe.fixture;
    bool fixtureMatchesExpected = loadedFixList.length == expectedFix.length;
    if (fixtureMatchesExpected) {
      for (int i = 0; i < expectedFix.length; i++) {
        final a = loadedFixList[i];
        final b = expectedFix[i];
        if (a.no != b.no ||
            a.stage != b.stage ||
            a.grup != b.grup ||
            a.a.kind != b.a.kind ||
            a.a.code != b.a.code ||
            a.b.kind != b.b.kind ||
            a.b.code != b.b.code) {
          fixtureMatchesExpected = false;
          break;
        }
      }
    }

    if (!fixtureMatchesExpected) {
      final oldResultsByMatch = <int, MatchResult>{};
      final oldRecordsByMatch = <int, MatchRecord>{};
      for (final oldM in loadedFixList) {
        final matchedNew = expectedFix.cast<MatchDef?>().firstWhere(
          (nm) =>
              nm != null &&
              nm.stage == oldM.stage &&
              nm.grup == oldM.grup &&
              nm.a.kind == oldM.a.kind &&
              nm.a.code == oldM.a.code &&
              nm.b.kind == oldM.b.kind &&
              nm.b.code == oldM.b.code,
          orElse: () => null,
        );
        if (matchedNew != null) {
          if (resMap.containsKey(oldM.no)) {
            oldResultsByMatch[matchedNew.no] = resMap[oldM.no]!;
          }
          if (recMap.containsKey(oldM.no)) {
            oldRecordsByMatch[matchedNew.no] = recMap[oldM.no]!;
          }
        }
      }
      tournament.fixture = expectedFix;
      tournament.results
        ..clear()
        ..addAll(oldResultsByMatch);
      tournament.matchRecords
        ..clear()
        ..addAll(oldRecordsByMatch);
    }

    tournament.applyAutoByes();
    return tournament;
  }

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}
