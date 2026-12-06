import 'package:flutter/material.dart';
import '../../core/tr_upper_formatter.dart';
import '../../core/badminton_core.dart';
import '../../core/school_sports_mode.dart';
import '../../core/team_match_model.dart';
import '../../core/pdf_service.dart';

class MatchesTab extends StatefulWidget {
  final Tournament tournament;
  final VoidCallback onChanged;
  final TournamentMode mode;

  const MatchesTab({
    super.key,
    required this.tournament,
    required this.onChanged,
    this.mode = TournamentMode.ilBirinciligi,
  });

  @override
  State<MatchesTab> createState() => _MatchesTabState();
}

class _MatchesTabState extends State<MatchesTab> {
  String _filter = 'ALL';
  final Set<int> _selectedMatchNos = <int>{};
  bool _selectionMode = false;

  List<MatchDef> get _filtered {
    final list = widget.tournament.fixture;
    switch (_filter) {
      case 'G':
        return list.where((m) => m.stage == 'G').toList();
      case 'KO':
        return list.where((m) => m.stage != 'G').toList();
      case 'PENDING':
        return list.where((m) {
          final r = widget.tournament.resultOf(m.no);
          return r == null || (!r.bye && r.winner == null);
        }).toList();
      default:
        return list;
    }
  }

  void _toggleSelect(int matchNo) {
    setState(() {
      if (_selectedMatchNos.contains(matchNo)) {
        _selectedMatchNos.remove(matchNo);
        if (_selectedMatchNos.isEmpty) {
          _selectionMode = false;
        }
      } else {
        _selectedMatchNos.add(matchNo);
      }
    });
  }

  void _selectAllFiltered() {
    final visibleNos = _filtered.map((m) => m.no).toList();
    setState(() {
      if (_selectedMatchNos.length == visibleNos.length && visibleNos.isNotEmpty) {
        _selectedMatchNos.clear();
        _selectionMode = false;
      } else {
        _selectedMatchNos
          ..clear()
          ..addAll(visibleNos);
        _selectionMode = visibleNos.isNotEmpty;
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedMatchNos.clear();
      _selectionMode = false;
    });
  }

  Future<void> _openSelectedSheets() async {
    if (_selectedMatchNos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen önce yazdırılacak maç kağıtlarını seçin.')),
      );
      return;
    }
    final ordered = widget.tournament.fixture
        .where((m) => _selectedMatchNos.contains(m.no))
        .map((m) => m.no)
        .toList();
    if (ordered.isEmpty) return;
    await PdfService.previewMatchSheets(context, widget.tournament, ordered);
  }

  bool get _isSchoolMode => widget.mode.isTeamMode;
  String get _storeCat => widget.mode.storeKey(widget.tournament.category);

  int _displayMatchNoForSection(String secKey, MatchDef m, List<MatchDef> secMatches) {
    if (!_isSchoolMode) return m.no;
    if (secKey.startsWith('G_')) {
      final allGroupMatches = widget.tournament.fixture
          .where((item) => item.stage == 'G' && item.grup == m.grup)
          .toList();
      final idx = allGroupMatches.indexWhere((item) => item.no == m.no);
      return idx >= 0 ? idx + 1 : m.no;
    }
    final idx = secMatches.indexWhere((item) => item.no == m.no);
    return idx >= 0 ? idx + 1 : m.no;
  }

  int _schoolGroupMatchIndex(MatchDef m) {
    if (m.stage != 'G' || m.grup.isEmpty) return m.no;
    final groupList = widget.tournament.fixture
        .where((item) => item.stage == 'G' && item.grup == m.grup)
        .toList();
    final idx = groupList.indexWhere((item) => item.no == m.no);
    return idx >= 0 ? idx + 1 : m.no;
  }

  TeamMatchSheet _sheetForMatch(MatchDef m) {
    final t = widget.tournament;
    final ka = t.resolve(m.a) ?? m.a.code;
    final kb = t.resolve(m.b) ?? m.b.code;
    final teamA = t.nameOf(ka).trim().isNotEmpty ? t.nameOf(ka).trim() : ka;
    final teamB = t.nameOf(kb).trim().isNotEmpty ? t.nameOf(kb).trim() : kb;
    final rosterA = SchoolSportsStore.rosterFor(category: _storeCat, teamCode: ka).activePlayers;
    final rosterB = SchoolSportsStore.rosterFor(category: _storeCat, teamCode: kb).activePlayers;
    final effectiveNo = _isSchoolMode && m.stage == 'G' ? _schoolGroupMatchIndex(m) : m.no;

    return TeamMatchStore.sheetFor(
      category: _storeCat,
      matchNo: effectiveNo,
      groupLabel: m.grup,
      codeA: ka,
      teamA: teamA,
      codeB: kb,
      teamB: teamB,
      rosterA: rosterA,
      rosterB: rosterB,
    );
  }

  Future<void> _openTeamMatchDialog(MatchDef m) async {
    final t = widget.tournament;
    final ka = t.resolve(m.a);
    final kb = t.resolve(m.b);
    if (ka == null || kb == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önceki tur sonuçları henüz netleşmedi.')),
      );
      return;
    }

    final sheet = _sheetForMatch(m);
    final draft = TeamMatchSheet.fromJson(sheet.toJson());

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setDlg) {
          final warnings = draft.allRosterWarnings();
          final mq = MediaQuery.of(innerCtx);
          final isMobile = mq.size.width < 720;
          final dlgW = (mq.size.width - (isMobile ? 20 : 40)).clamp(300.0, 1020.0);
          final dlgH = (mq.size.height - (isMobile ? 160 : 180)).clamp(320.0, 590.0);

          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 20, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            contentPadding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            title: Row(
              children: [
                const Icon(Icons.swap_horiz_rounded, color: Color(0xFF00ACC1)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Eşleştirme • Maç #${sheet.matchNo}',
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: dlgW,
              height: dlgH,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!isMobile)
                    Row(
                      children: [
                        const SizedBox(width: 98),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 14, right: 14, bottom: 8),
                            child: Text(
                              draft.teamA,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                            ),
                          ),
                        ),
                        const SizedBox(width: 36),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 14, right: 14, bottom: 8),
                            child: Text(
                              draft.teamB,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                      ],
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '${draft.teamA}  VS  ${draft.teamB}',
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                      ),
                    ),
                  if (warnings.isNotEmpty) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.redAccent),
                      ),
                      child: Text(
                        warnings.first,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.red.shade900,
                        ),
                      ),
                    ),
                  ],
                  Expanded(
                    child: ListView.separated(
                      itemCount: draft.subMatches.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (listCtx, idx) => _buildCompactPairingRow(
                        context: listCtx,
                        draft: draft,
                        entry: draft.subMatches[idx],
                        isMobile: isMobile,
                        onUpdated: () => setDlg(() {}),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            actions: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.end,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => PdfService.previewSchoolTeamFixtureSheet(context, t, draft),
                    icon: const Icon(Icons.print_rounded, size: 17),
                    label: const Text('Takım Fikstürü'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      final currentWarnings = draft.allRosterWarnings();
                      if (currentWarnings.isNotEmpty) {
                        setDlg(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: Colors.red.shade800,
                            content: Text(currentWarnings.first),
                          ),
                        );
                        return;
                      }
                      TeamMatchStore.saveSheet(_storeCat, m.no, draft);
                      PdfService.previewSchoolFiveMatchSheets(context, t, draft);
                    },
                    icon: const Icon(Icons.print_rounded, size: 17),
                    label: const Text('Maç Kağıtları'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('İptal'),
                  ),
                  FilledButton.icon(
                    onPressed: () {
                      final currentWarnings = draft.allRosterWarnings();
                      if (currentWarnings.isNotEmpty) {
                        setDlg(() {});
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: Colors.red.shade800,
                            content: Text(currentWarnings.first),
                          ),
                        );
                        return;
                      }
                      TeamMatchStore.saveSheet(_storeCat, m.no, draft);
                      widget.onChanged();
                      setState(() {});
                      Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.check, size: 17),
                    label: const Text('Kaydet'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  bool optionsContains(List<String> list, String item) {
    final u = item.trim().toUpperCase();
    return list.any((e) => e.trim().toUpperCase() == u);
  }

  Future<void> _pickPlayerFromClubDialog({
    required BuildContext context,
    required String clubName,
    required List<String> rosterOptions,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) async {
    final uniquePlayers = <String>[];
    for (final r in rosterOptions) {
      final clean = trUpper(r.trim());
      if (clean.isNotEmpty && !optionsContains(uniquePlayers, clean)) {
        uniquePlayers.add(clean);
      }
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          clubName.trim().isEmpty ? 'Sporcu Seç' : '$clubName — Sporcular',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: (MediaQuery.of(ctx).size.width - 32).clamp(280.0, 420.0),
          child: uniquePlayers.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Bu kulübe kayıtlı sporcu bulunamadı.',
                    style: TextStyle(fontSize: 12.5),
                  ),
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: uniquePlayers.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, idx) {
                      final pName = uniquePlayers[idx];
                      final isSelected = trUpper(currentValue.trim()) == pName;
                      return ListTile(
                        dense: true,
                        selected: isSelected,
                        leading: CircleAvatar(
                          radius: 13,
                          child: Text('${idx + 1}', style: const TextStyle(fontSize: 11)),
                        ),
                        title: Text(
                          pName,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded, size: 18)
                            : null,
                        onTap: () {
                          onSelected(pName);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              onSelected('');
              Navigator.pop(ctx);
            },
            child: const Text('Boşalt'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySlotBox({
    required BuildContext context,
    required String clubName,
    required List<String> rosterOptions,
    required String value,
    required ValueChanged<String> onChanged,
    String? hintLabel,
  }) {
    final cleanVal = trUpper(value.trim());

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _pickPlayerFromClubDialog(
          context: context,
          clubName: clubName,
          rosterOptions: rosterOptions,
          currentValue: cleanVal,
          onSelected: onChanged,
        ),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.45),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: cleanVal.isNotEmpty
                  ? const Color(0xFF00ACC1)
                  : Theme.of(context).colorScheme.outlineVariant,
              width: cleanVal.isNotEmpty ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  cleanVal.isNotEmpty ? cleanVal : (hintLabel ?? 'Sporcu Seç'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: cleanVal.isNotEmpty ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12.5,
                    color: cleanVal.isNotEmpty
                        ? null
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const Icon(Icons.arrow_drop_down_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactPairingRow({
    required BuildContext context,
    required TeamMatchSheet draft,
    required TeamSubMatchEntry entry,
    required bool isMobile,
    required VoidCallback onUpdated,
  }) {
    final isDoubles = entry.isDoubles;
    String a1 = entry.playersA.isNotEmpty ? entry.playersA[0] : '';
    String a2 = entry.playersA.length > 1 ? entry.playersA[1] : '';
    String b1 = entry.playersB.isNotEmpty ? entry.playersB[0] : '';
    String b2 = entry.playersB.length > 1 ? entry.playersB[1] : '';

    void commitPlayers() {
      entry.playersA = [
        if (a1.trim().isNotEmpty) trUpper(a1.trim()),
        if (isDoubles && a2.trim().isNotEmpty) trUpper(a2.trim()),
      ];
      entry.playersB = [
        if (b1.trim().isNotEmpty) trUpper(b1.trim()),
        if (isDoubles && b2.trim().isNotEmpty) trUpper(b2.trim()),
      ];
      onUpdated();
    }

    if (isMobile) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.32),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              entry.slot,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: Color(0xFF00838F),
              ),
            ),
            const SizedBox(height: 6),
            _buildEmptySlotBox(
              context: context,
              clubName: draft.teamA,
              rosterOptions: draft.rosterA,
              value: a1,
              hintLabel: '${draft.teamA} (1)',
              onChanged: (v) {
                a1 = v;
                commitPlayers();
              },
            ),
            if (isDoubles) ...[
              const SizedBox(height: 5),
              _buildEmptySlotBox(
                context: context,
                clubName: draft.teamA,
                rosterOptions: draft.rosterA,
                value: a2,
                hintLabel: '${draft.teamA} (2)',
                onChanged: (v) {
                  a2 = v;
                  commitPlayers();
                },
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Center(
                child: Text('VS', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11)),
              ),
            ),
            _buildEmptySlotBox(
              context: context,
              clubName: draft.teamB,
              rosterOptions: draft.rosterB,
              value: b1,
              hintLabel: '${draft.teamB} (1)',
              onChanged: (v) {
                b1 = v;
                commitPlayers();
              },
            ),
            if (isDoubles) ...[
              const SizedBox(height: 5),
              _buildEmptySlotBox(
                context: context,
                clubName: draft.teamB,
                rosterOptions: draft.rosterB,
                value: b2,
                hintLabel: '${draft.teamB} (2)',
                onChanged: (v) {
                  b2 = v;
                  commitPlayers();
                },
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.32),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              entry.slot,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildEmptySlotBox(
                  context: context,
                  clubName: draft.teamA,
                  rosterOptions: draft.rosterA,
                  value: a1,
                  onChanged: (v) {
                    a1 = v;
                    commitPlayers();
                  },
                ),
                if (isDoubles) ...[
                  const SizedBox(height: 6),
                  _buildEmptySlotBox(
                    context: context,
                    clubName: draft.teamA,
                    rosterOptions: draft.rosterA,
                    value: a2,
                    onChanged: (v) {
                      a2 = v;
                      commitPlayers();
                    },
                  ),
                ],
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text('VS', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildEmptySlotBox(
                  context: context,
                  clubName: draft.teamB,
                  rosterOptions: draft.rosterB,
                  value: b1,
                  onChanged: (v) {
                    b1 = v;
                    commitPlayers();
                  },
                ),
                if (isDoubles) ...[
                  const SizedBox(height: 6),
                  _buildEmptySlotBox(
                    context: context,
                    clubName: draft.teamB,
                    rosterOptions: draft.rosterB,
                    value: b2,
                    onChanged: (v) {
                      b2 = v;
                      commitPlayers();
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openTeamScoreDialog(MatchDef m) async {
    final t = widget.tournament;
    final ka = t.resolve(m.a);
    final kb = t.resolve(m.b);
    if (ka == null || kb == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önceki tur sonuçları henüz netleşmedi.')),
      );
      return;
    }

    final sheet = _sheetForMatch(m);
    final draft = TeamMatchSheet.fromJson(sheet.toJson());
    final rowControllers = List.generate(
      draft.subMatches.length,
      (rIdx) {
        final sm = draft.subMatches[rIdx];
        return List.generate(
          3,
          (sIdx) {
            final aVal = sm.sets.length > sIdx && sm.sets[sIdx].isNotEmpty
                ? '${sm.sets[sIdx][0]}'
                : '';
            final bVal = sm.sets.length > sIdx && sm.sets[sIdx].length > 1
                ? '${sm.sets[sIdx][1]}'
                : '';
            return [
              TextEditingController(text: aVal),
              TextEditingController(text: bVal),
            ];
          },
        );
      },
    );

    final int targetPts = (t.info['okul_set_sayisi'] ?? widget.mode.defaultSetPoints).trim() == '21' ? 21 : 15;

    String? subWinnerTarget(List<List<int>> sets) {
      return TeamSubMatchEntry.schoolSubMatchWinner(sets, targetPoints: targetPts);
    }

    int schoolWinsSide(TeamMatchSheet s, String side) {
      int c = 0;
      for (final sm in s.subMatches) {
        final w = sm.walkoverWinner ?? subWinnerTarget(sm.sets);
        if (w == side) c++;
      }
      return c;
    }

    String? teamOverallWinner(TeamMatchSheet s) {
      final wA = schoolWinsSide(s, 'A');
      final wB = schoolWinsSide(s, 'B');
      if (wA >= 3) return 'A';
      if (wB >= 3) return 'B';
      if (wA + wB == kTeamSubMatchSlots.length && wA != wB) {
        return wA > wB ? 'A' : 'B';
      }
      return null;
    }

    int teamPointsFor(TeamMatchSheet s, String side) {
      final overall = teamOverallWinner(s);
      if (overall == side) {
        final myWins = side == 'A' ? schoolWinsSide(s, 'A') : schoolWinsSide(s, 'B');
        return myWins >= 3 ? 2 : 0;
      }
      return 0;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setDlg) {
          final wA = schoolWinsSide(draft, 'A');
          final wB = schoolWinsSide(draft, 'B');
          final decidedW = wA >= 3 ? 'A' : (wB >= 3 ? 'B' : null);
          final overallW = teamOverallWinner(draft);
          final mq = MediaQuery.of(innerCtx);
          final isMobile = mq.size.width < 760;
          final dlgW = (mq.size.width - (isMobile ? 16 : 40)).clamp(300.0, 1040.0);
          final dlgH = (mq.size.height - (isMobile ? 150 : 160)).clamp(360.0, 670.0);

          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            titlePadding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            title: Row(
              children: [
                const Icon(Icons.scoreboard_rounded, color: Color(0xFF00ACC1)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Skor • Maç #${draft.matchNo}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                Chip(label: Text('$wA - $wB')),
              ],
            ),
            content: SizedBox(
              width: dlgW,
              height: dlgH,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: draft.subMatches.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (listCtx, idx) => _buildCompactScoreRowWithControllers(
                        context: listCtx,
                        draft: draft,
                        entry: draft.subMatches[idx],
                        ctrls: rowControllers[idx],
                        isMobile: isMobile,
                        onUpdated: () => setDlg(() {}),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00ACC1).withOpacity(0.09),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF00ACC1).withOpacity(0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'GÜNCEL PUAN & AVERAJ',
                              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
                            ),
                            if (decidedW != null)
                              Flexible(
                                child: Text(
                                  '${decidedW == 'A' ? draft.teamA : draft.teamB} Kazandı',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: Colors.teal.shade800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (isMobile)
                          Column(
                            children: [
                              _buildLiveTeamStandingTile(
                                context: innerCtx,
                                draft: draft,
                                side: 'A',
                                teamName: draft.teamA,
                                tourPts: teamPointsFor(draft, 'A'),
                                wins: wA,
                                losses: wB,
                                matchDiff: wA - wB,
                                pointDiff: draft.pointDiffA,
                                overallWinner: overallW,
                                isLeader: overallW == 'A',
                              ),
                              const SizedBox(height: 6),
                              _buildLiveTeamStandingTile(
                                context: innerCtx,
                                draft: draft,
                                side: 'B',
                                teamName: draft.teamB,
                                tourPts: teamPointsFor(draft, 'B'),
                                wins: wB,
                                losses: wA,
                                matchDiff: wB - wA,
                                pointDiff: draft.pointDiffB,
                                overallWinner: overallW,
                                isLeader: overallW == 'B',
                              ),
                            ],
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: _buildLiveTeamStandingTile(
                                  context: innerCtx,
                                  draft: draft,
                                  side: 'A',
                                  teamName: draft.teamA,
                                  tourPts: teamPointsFor(draft, 'A'),
                                  wins: wA,
                                  losses: wB,
                                  matchDiff: wA - wB,
                                  pointDiff: draft.pointDiffA,
                                  overallWinner: overallW,
                                  isLeader: overallW == 'A',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildLiveTeamStandingTile(
                                  context: innerCtx,
                                  draft: draft,
                                  side: 'B',
                                  teamName: draft.teamB,
                                  tourPts: teamPointsFor(draft, 'B'),
                                  wins: wB,
                                  losses: wA,
                                  matchDiff: wB - wA,
                                  pointDiff: draft.pointDiffB,
                                  overallWinner: overallW,
                                  isLeader: overallW == 'B',
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('İptal'),
              ),
              FilledButton.icon(
                onPressed: () {
                  TeamMatchStore.saveSheet(_storeCat, m.no, draft);
                  final wA = schoolWinsSide(draft, 'A');
                  final wB = schoolWinsSide(draft, 'B');
                  final sets = [[wA, wB]];
                  final String? winSide = (wA >= 3 && wB == 0)
                      ? 'A'
                      : ((wB >= 3 && wA == 0) ? 'B' : null);
                  if (winSide != null) {
                    t.setResult(m.no, sets, wo: false);
                    t.results[m.no] = MatchResult(
                      sets: sets,
                      bye: false,
                      walkoverWinner: winSide,
                    );
                  } else if (wA > 0 || wB > 0) {
                    t.matchRecord(m.no).sets = sets;
                    t.matchRecord(m.no).wo = false;
                    t.results[m.no] = MatchResult(
                      sets: sets,
                      bye: false,
                      walkoverWinner: null,
                    );
                  } else {
                    t.clearResult(m.no);
                  }
                  widget.onChanged();
                  setState(() {});
                  Navigator.pop(ctx);
                },
                icon: const Icon(Icons.check),
                label: const Text('Skorları Kaydet'),
              ),
            ],
          );
        },
      ),
    );
  }

  int _pointsAgainstBy(TeamMatchSheet sheet, String side) {
    int total = 0;
    for (final sm in sheet.subMatches) {
      for (final s in sm.sets) {
        if (s.length >= 2) {
          total += side == 'A' ? s[1] : s[0];
        }
      }
    }
    return total;
  }

  Widget _buildLiveTeamStandingTile({
    required BuildContext context,
    required TeamMatchSheet draft,
    required String side,
    required String teamName,
    required int tourPts,
    required int wins,
    required int losses,
    required int matchDiff,
    required int pointDiff,
    required String? overallWinner,
    required bool isLeader,
  }) {
    final mAvStr = matchDiff >= 0 ? '+$matchDiff' : '$matchDiff';
    final pAvStr = pointDiff >= 0 ? '+$pointDiff' : '$pointDiff';
    final ptsFor = side == 'A' ? draft.totalPointsA : draft.totalPointsB;
    final ptsAgainst = _pointsAgainstBy(draft, side);
    final isLoser = (side == 'A' && overallWinner == 'B') ||
        (side == 'B' && overallWinner == 'A');
    final galibiyetDurumu = isLeader
        ? 'GALİP'
        : (isLoser ? 'MAĞLUP' : (wins > 0 || losses > 0 ? 'DEVAM EDİYOR' : 'BEKLİYOR'));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isLeader
            ? Colors.teal.withOpacity(0.14)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLeader ? Colors.teal : Theme.of(context).colorScheme.outlineVariant,
          width: isLeader ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  teamName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ),
              const SizedBox(width: 6),
              Chip(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                label: Text(
                  '$tourPts PUAN',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10.5),
                ),
              ),
            ],
          ),
          Text(
            '$galibiyetDurumu • Alt Maç: $wins G - $losses M • Sayı Av.: $pAvStr • Maç Av.: $mAvStr ($ptsFor/$ptsAgainst)',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactScoreRowWithControllers({
    required BuildContext context,
    required TeamMatchSheet draft,
    required TeamSubMatchEntry entry,
    required List<List<TextEditingController>> ctrls,
    required bool isMobile,
    required VoidCallback onUpdated,
  }) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pairA = entry.playersA.where((e) => e.trim().isNotEmpty).join(' / ');
    final pairB = entry.playersB.where((e) => e.trim().isNotEmpty).join(' / ');
    final leftPlayerTitle = pairA.isNotEmpty ? pairA : '—';
    final rightPlayerTitle = pairB.isNotEmpty ? pairB : '—';

    void syncSetsFromInputs() {
      final parsed = <List<int>>[];
      for (final pair in ctrls) {
        final aV = int.tryParse(pair[0].text.trim());
        final bV = int.tryParse(pair[1].text.trim());
        if (aV != null && bV != null) {
          parsed.add([aV, bV]);
        }
      }
      entry.sets = parsed;
      entry.walkoverWinner = null;
      onUpdated();
    }

    Widget setScoreCell(int sIdx, int sideIdx) {
      final hasVal = ctrls[sIdx][sideIdx].text.trim().isNotEmpty;
      final borderCol = hasVal
          ? cs.primary.withOpacity(0.85)
          : (isDark ? cs.outline : const Color(0xFF94A3B8));
      final fillCol = isDark ? const Color(0xFF1E293B) : Colors.white;
      final txtCol = isDark ? Colors.white : const Color(0xFF0F172A);

      return SizedBox(
        width: isMobile ? 42 : 56,
        height: 32,
        child: TextField(
          controller: ctrls[sIdx][sideIdx],
          textAlign: TextAlign.center,
          textAlignVertical: TextAlignVertical.center,
          keyboardType: TextInputType.number,
          style: TextStyle(
            fontSize: isMobile ? 13.5 : 15,
            fontWeight: FontWeight.w900,
            color: txtCol,
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: fillCol,
            contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 7),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: borderCol, width: 1.2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: borderCol, width: 1.2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: cs.primary, width: 1.8),
            ),
          ),
          onChanged: (_) => syncSetsFromInputs(),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 14, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.32),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isMobile) ...[
            Text(
              entry.slot,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: Color(0xFF00838F)),
            ),
            const SizedBox(height: 2),
            Text(
              '$leftPlayerTitle  vs  $rightPlayerTitle',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
            ),
          ] else
            Row(
              children: [
                SizedBox(
                  width: 82,
                  child: Text(
                    entry.slot,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                  ),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          leftPlayerTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ),
                      const SizedBox(width: 24),
                      const Text(
                        'VS',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
                      ),
                      const SizedBox(width: 24),
                      Flexible(
                        child: Text(
                          rightPlayerTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.left,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 82),
              ],
            ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int sIdx = 0; sIdx < 3; sIdx++) ...[
                  if (sIdx > 0) SizedBox(width: isMobile ? 10 : 18),
                  Column(
                    children: [
                      Row(
                        children: [
                          setScoreCell(sIdx, 0),
                          const SizedBox(width: 3),
                          setScoreCell(sIdx, 1),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${sIdx + 1}.SET',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openScore(MatchDef m) async {
    if (_isSchoolMode) {
      await _openTeamMatchDialog(m);
      return;
    }
    final t = widget.tournament;
    final ka = t.resolve(m.a);
    final kb = t.resolve(m.b);
    if (ka == null || kb == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önceki tur sonuçları henüz netleşmedi.')),
      );
      return;
    }

    final existing = t.resultOf(m.no);
    final existingRec = t.matchRecords[m.no];
    final initialWo = (existing?.walkoverWinner != null) || (existingRec?.wo == true);

    final outcome = await showDialog<_ScoreDialogResult>(
      context: context,
      builder: (_) => _ScoreDialog(
        matchNo: m.no,
        sideALabel: '$ka — ${t.nameOf(ka)}',
        sideBLabel: '$kb — ${t.nameOf(kb)}',
        initialSets: existing?.sets,
        initialWo: initialWo,
        initialWoWinner: existing?.walkoverWinner,
      ),
    );
    if (outcome == null) return;

    if (outcome.cleared) {
      t.clearResult(m.no);
    } else {
      t.setResult(m.no, outcome.sets, wo: outcome.wo);
    }
    widget.onChanged();
    setState(() {});
  }

  Widget _buildMatchSideLabel({
    required String text,
    required bool isWinner,
    required bool isDark,
  }) {
    if (!isWinner) {
      return Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w600),
      );
    }
    final Color winColor = isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: winColor.withOpacity(isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: winColor.withOpacity(isDark ? 0.75 : 0.65),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 16, color: winColor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              style: TextStyle(fontWeight: FontWeight.bold, color: winColor),
            ),
          ),
        ],
      ),
    );
  }

  String _stageText(MatchDef m) {
    if (m.stage == 'G') {
      return widget.tournament.isLeague ? 'Lig Usulü' : '${m.grup} Grubu';
    }
    return kStageNames[m.stage] ?? m.stage;
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tournament;
    final list = _filtered;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final isMobile = MediaQuery.of(context).size.width < 680;

    final totalCount = t.fixture.length;
    final pendingCount = t.fixture.where((m) {
      final r = t.resultOf(m.no);
      return r == null || (!r.bye && r.winner == null);
    }).length;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                label: Text('Tümü ($totalCount)'),
                selected: _filter == 'ALL',
                onSelected: (_) => setState(() => _filter = 'ALL'),
              ),
              if (!t.isLeague)
                FilterChip(
                  label: const Text('Gruplar'),
                  selected: _filter == 'G',
                  onSelected: (_) => setState(() => _filter = 'G'),
                ),
              if (!t.isLeague)
                FilterChip(
                  label: const Text('Eleme'),
                  selected: _filter == 'KO',
                  onSelected: (_) => setState(() => _filter = 'KO'),
                ),
              FilterChip(
                label: Text('Bekleyen ($pendingCount)'),
                selected: _filter == 'PENDING',
                onSelected: (_) => setState(() => _filter = 'PENDING'),
              ),
              OutlinedButton.icon(
                onPressed: () => PdfService.previewMatchSheet(context, t, 0),
                icon: const Icon(Icons.note_add_outlined, size: 17),
                label: const Text('Boş Maç Kağıdı'),
              ),
              if (_selectionMode) ...[
                FilledButton.icon(
                  onPressed: _openSelectedSheets,
                  icon: const Icon(Icons.print, size: 17),
                  label: Text('Yazdır (${_selectedMatchNos.length})'),
                ),
                TextButton.icon(
                  onPressed: _selectAllFiltered,
                  icon: const Icon(Icons.select_all, size: 17),
                  label: const Text('Tümünü Seç'),
                ),
                IconButton(
                  tooltip: 'Seçimi Temizle',
                  onPressed: _clearSelection,
                  icon: const Icon(Icons.close),
                ),
              ] else ...[
                FilledButton.tonalIcon(
                  onPressed: () {
                    setState(() {
                      _selectionMode = true;
                      if (_selectedMatchNos.isEmpty && list.isNotEmpty) {
                        _selectedMatchNos.add(list.first.no);
                      }
                    });
                  },
                  icon: const Icon(Icons.print_outlined, size: 17),
                  label: const Text('Toplu Yazdır'),
                ),
              ],
            ],
          ),
        ),
        if (_selectionMode)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cs.primary.withOpacity(0.35)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Yazdırılacak maçları seçin (${_selectedMatchNos.length} maç seçili).',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: cs.primary),
                  ),
                ),
                TextButton(
                  onPressed: _openSelectedSheets,
                  child: const Text('Önizle'),
                ),
              ],
            ),
          ),
        Expanded(
          child: _buildGroupedMatchList(context, t, list, isDark, cs, isMobile),
        ),
      ],
    );
  }

  Widget _buildGroupedMatchList(
    BuildContext context,
    Tournament t,
    List<MatchDef> list,
    bool isDark,
    ColorScheme cs,
    bool isMobile,
  ) {
    final sections = <({
      String key,
      String badge,
      String title,
      String subtitle,
      bool isGroup,
      List<MatchDef> matches,
    })>[];

    for (final g in t.groups) {
      final gMatches = list.where((m) => m.stage == 'G' && m.grup == g).toList();
      if (gMatches.isEmpty) continue;
      final doneCount = gMatches.where((m) {
        final r = t.resultOf(m.no);
        return r != null && (r.bye || r.winner != null);
      }).length;
      final filledPlayers = t.players
          .where((p) => p.kura.startsWith(g) && p.ad.trim().isNotEmpty && !t.isBay(p.kura))
          .length;
      sections.add((
        key: 'G_$g',
        badge: g,
        title: t.isLeague ? '$g Grubu (Lig Usulü)' : '$g Grubu',
        subtitle:
            '$doneCount / ${gMatches.length} Maç Tamamlandı • $filledPlayers / ${t.groupSize} Sporcu',
        isGroup: true,
        matches: gMatches,
      ));
    }

    const koOrder = ['R32', 'R16', 'QF', 'SF', 'B34', 'F'];
    for (final st in koOrder) {
      final sMatches = list.where((m) => m.stage == st).toList();
      if (sMatches.isEmpty) continue;
      final doneCount = sMatches.where((m) {
        final r = t.resultOf(m.no);
        return r != null && (r.bye || r.winner != null);
      }).length;
      sections.add((
        key: 'KO_$st',
        badge: st,
        title: kStageNames[st] ?? st,
        subtitle: '$doneCount / ${sMatches.length} Maç Tamamlandı',
        isGroup: false,
        matches: sMatches,
      ));
    }

    if (sections.isEmpty) {
      return const Center(
        child: Text('Bu filtrede gösterilecek maç bulunmuyor.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      itemCount: sections.length,
      itemBuilder: (ctx, sIdx) {
        final sec = sections[sIdx];
        final allDone = sec.matches.every((m) {
          final r = t.resultOf(m.no);
          return r != null && (r.bye || r.winner != null);
        });
        final Color headColor = allDone
            ? Colors.teal
            : (sec.isGroup ? cs.primary : Colors.deepOrange);

        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            key: PageStorageKey('matches_sec_${t.category}_${_filter}_${sec.key}'),
            initiallyExpanded: t.isLeague || sections.length == 1,
            leading: CircleAvatar(
              backgroundColor: headColor.withOpacity(isDark ? 0.24 : 0.14),
              foregroundColor: headColor,
              child: Text(
                sec.badge,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
            title: Text(
              sec.title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            subtitle: Text(
              sec.subtitle,
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
            children: [
              for (final m in sec.matches)
                _buildMatchCard(
                  ctx,
                  t,
                  m,
                  isDark,
                  cs,
                  isMobile,
                  displayNo: _displayMatchNoForSection(sec.key, m, sec.matches),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMatchCard(
    BuildContext context,
    Tournament t,
    MatchDef m,
    bool isDark,
    ColorScheme cs,
    bool isMobile, {
    int? displayNo,
  }) {
    final shownNo = displayNo ?? m.no;
    final res = t.resultOf(m.no);
    final rec = t.matchRecords[m.no];
    final isSelected = _selectedMatchNos.contains(m.no);
    final sideAText = t.displaySide(m.a);
    final sideBText = t.displaySide(m.b);
    final isResolved = !sideAText.contains('#') && !sideBText.contains('#');
    String? winnerSide = res?.winner;
    if (_isSchoolMode && res != null && !res.bye) {
      final hasTeamSubMatchScore = res.sets.length == 1 &&
          res.sets.first.length >= 2 &&
          (res.sets.first[0] > 0 || res.sets.first[1] > 0);
      if (hasTeamSubMatchScore) {
        final sA = res.sets.first[0];
        final sB = res.sets.first[1];
        winnerSide = (sA >= 3 && sB == 0) ? 'A' : ((sB >= 3 && sA == 0) ? 'B' : null);
      } else if (res.walkoverWinner != null && res.sets.isEmpty) {
        winnerSide = null;
      }
    }
    final isFinished = _isSchoolMode
        ? (res != null && (res.bye || winnerSide != null))
        : (res != null && (res.bye || res.winner != null));

    final Color badgeBg = isFinished
        ? Colors.teal.withOpacity(isDark ? 0.24 : 0.16)
        : isResolved
            ? cs.primary.withOpacity(isDark ? 0.22 : 0.13)
            : cs.surfaceContainerHigh;
    final Color badgeFg = isFinished
        ? Colors.teal
        : isResolved
            ? cs.primary
            : cs.onSurfaceVariant;

    final Color? cardColor = isSelected
        ? cs.primary.withOpacity(isDark ? 0.18 : 0.08)
        : cs.surfaceContainerHighest.withOpacity(0.28);

    final subtitleText = [
      _stageText(m),
      if (_isSchoolMode && res != null && !res.bye && res.sets.length == 1 && res.sets.first.length >= 2 && (res.sets.first[0] > 0 || res.sets.first[1] > 0))
        'Alt Maç: ${res.sets.first[0]}-${res.sets.first[1]}'
      else if (res != null && res.scoreText().isNotEmpty)
        res.scoreText()
      else
        'Oynanmadı',
      if (rec != null && rec.kort.trim().isNotEmpty) 'Saha: ${rec.kort.trim()}',
      if (rec != null && rec.hakem.trim().isNotEmpty) 'Hakem: ${rec.hakem.trim()}',
    ].join(' • ');

    final actionButtons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!_isSchoolMode) ...[
          Tooltip(
            message: 'Resmi Maç Kağıdı PDF',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => PdfService.previewMatchSheet(context, t, m.no),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: _StylishPdfBadge(size: 26),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        if (_isSchoolMode) ...[
          OutlinedButton(
            onPressed: () => _openTeamMatchDialog(m),
            child: const Text('Eşleştir'),
          ),
          const SizedBox(width: 6),
          FilledButton.tonal(
            onPressed: () => _openTeamScoreDialog(m),
            child: Text(res != null && res.scoreText().isNotEmpty ? 'Skor Düzenle' : 'Skor Gir'),
          ),
        ] else
          FilledButton.tonal(
            onPressed: () => _openScore(m),
            child: Text(res != null && res.scoreText().isNotEmpty ? 'Düzenle' : 'Skor Gir'),
          ),
      ],
    );

    return Card(
      margin: const EdgeInsets.only(top: 6),
      elevation: 0,
      color: cardColor,
      shape: isSelected
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: cs.primary, width: 1.5),
            )
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _selectionMode ? () => _toggleSelect(m.no) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (_selectionMode)
                    Checkbox(
                      visualDensity: VisualDensity.compact,
                      value: isSelected,
                      onChanged: (_) => _toggleSelect(m.no),
                    ),
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: badgeBg,
                    foregroundColor: badgeFg,
                    child: Text(
                      '#$shownNo',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _buildMatchSideLabel(
                              text: sideAText,
                              isWinner: winnerSide == 'A',
                              isDark: isDark,
                            ),
                            Text(
                              'vs',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            _buildMatchSideLabel(
                              text: sideBText,
                              isWinner: winnerSide == 'B',
                              isDark: isDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitleText,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (!isMobile) actionButtons,
                ],
              ),
              if (isMobile) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: actionButtons,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StylishPdfBadge extends StatelessWidget {
  final double size;

  const _StylishPdfBadge({this.size = 26});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StylishPdfBadgePainter(isDark: isDark),
      ),
    );
  }
}

class _StylishPdfBadgePainter extends CustomPainter {
  final bool isDark;

  const _StylishPdfBadgePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final foldSize = w * 0.25;
    final left = w * 0.14;
    final right = w * 0.86;
    final top = h * 0.08;
    final bottom = h * 0.92;

    final shadowPath = Path()
      ..moveTo(left + 1.0, top + 1.5)
      ..lineTo(right - foldSize + 1.0, top + 1.5)
      ..lineTo(right + 1.0, top + foldSize + 1.5)
      ..lineTo(right + 1.0, bottom + 1.5)
      ..lineTo(left + 1.0, bottom + 1.5)
      ..close();
    canvas.drawPath(
      shadowPath,
      Paint()..color = Colors.black.withOpacity(isDark ? 0.35 : 0.14),
    );

    final pagePath = Path()
      ..moveTo(left, top)
      ..lineTo(right - foldSize, top)
      ..lineTo(right, top + foldSize)
      ..lineTo(right, bottom)
      ..lineTo(left, bottom)
      ..close();

    final rect = Rect.fromLTRB(left, top, right, bottom);
    canvas.drawPath(
      pagePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF5252), Color(0xFFD32F2F), Color(0xFF9A0007)],
        ).createShader(rect),
    );

    final foldPath = Path()
      ..moveTo(right - foldSize, top)
      ..lineTo(right - foldSize, top + foldSize)
      ..lineTo(right, top + foldSize)
      ..close();
    canvas.drawPath(
      foldPath,
      Paint()..color = const Color(0xFFFFCDD2).withOpacity(0.92),
    );

    canvas.drawPath(
      pagePath,
      Paint()
        ..color = Colors.white.withOpacity(0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: 'PDF',
        style: TextStyle(
          color: Colors.white,
          fontSize: w * 0.27,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(
        (w - textPainter.width) / 2,
        top + (bottom - top) * 0.46,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _StylishPdfBadgePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _ScoreDialogResult {
  final List<List<int>> sets;
  final bool wo;
  final bool cleared;

  const _ScoreDialogResult({
    this.sets = const [],
    this.wo = false,
    this.cleared = false,
  });
}

class _ScoreDialog extends StatefulWidget {
  final int matchNo;
  final String sideALabel;
  final String sideBLabel;
  final List<List<int>>? initialSets;
  final bool initialWo;
  final String? initialWoWinner;

  const _ScoreDialog({
    required this.matchNo,
    required this.sideALabel,
    required this.sideBLabel,
    this.initialSets,
    this.initialWo = false,
    this.initialWoWinner,
  });

  @override
  State<_ScoreDialog> createState() => _ScoreDialogState();
}

class _ScoreDialogState extends State<_ScoreDialog> {
  late bool _wo;
  String? _woWinner;
  int _activeSet = 0;
  late List<List<TextEditingController>> _controllers;

  @override
  void initState() {
    super.initState();
    _wo = widget.initialWo;
    final init = widget.initialSets ?? const <List<int>>[];

    if (_wo) {
      if (widget.initialWoWinner == 'A' || widget.initialWoWinner == 'B') {
        _woWinner = widget.initialWoWinner;
      } else if (init.isNotEmpty && init.first.length >= 2) {
        _woWinner = init.first[1] > init.first[0] ? 'B' : 'A';
      } else {
        _woWinner = 'A';
      }
    }

    _controllers = List.generate(3, (s) {
      final aVal = (s < init.length && init[s].isNotEmpty) ? '${init[s][0]}' : '';
      final bVal = (s < init.length && init[s].length > 1) ? '${init[s][1]}' : '';
      return [
        TextEditingController(text: aVal),
        TextEditingController(text: bVal),
      ];
    });

    if (_wo && _woWinner != null && init.isEmpty) {
      _fillWalkoverScores(_woWinner!);
    }

    for (int s = 0; s < 3; s++) {
      final a = int.tryParse(_controllers[s][0].text.trim());
      final b = int.tryParse(_controllers[s][1].text.trim());
      if (a == null || b == null || !setFinished(a, b)) {
        _activeSet = s;
        break;
      }
    }
  }

  @override
  void dispose() {
    for (final pair in _controllers) {
      for (final c in pair) {
        c.dispose();
      }
    }
    super.dispose();
  }

  void _fillWalkoverScores(String side) {
    final aWin = side == 'A';
    _controllers[0][0].text = aWin ? '21' : '0';
    _controllers[0][1].text = aWin ? '0' : '21';
    _controllers[1][0].text = aWin ? '21' : '0';
    _controllers[1][1].text = aWin ? '0' : '21';
    _controllers[2][0].text = '';
    _controllers[2][1].text = '';
  }

  void _toggleWalkover(String side, bool selected) {
    setState(() {
      if (selected) {
        _wo = true;
        _woWinner = side;
        _activeSet = 0;
        _fillWalkoverScores(side);
      } else {
        _wo = false;
        _woWinner = null;
        for (final pair in _controllers) {
          pair[0].text = '';
          pair[1].text = '';
        }
      }
    });
  }

  void _clearAllScores() {
    setState(() {
      _wo = false;
      _woWinner = null;
      _activeSet = 0;
      for (final pair in _controllers) {
        pair[0].clear();
        pair[1].clear();
      }
    });
  }

  int _valOf(int setIdx, int sideIdx) {
    return int.tryParse(_controllers[setIdx][sideIdx].text.trim()) ?? 0;
  }

  void _stepScore(int setIdx, int sideIdx, int delta) {
    final next = (_valOf(setIdx, sideIdx) + delta).clamp(0, 30);
    setState(() {
      _wo = false;
      _woWinner = null;
      _controllers[setIdx][sideIdx].text = '$next';
      if (_controllers[setIdx][1 - sideIdx].text.trim().isEmpty) {
        _controllers[setIdx][1 - sideIdx].text = '0';
      }
    });
  }

  (int, int) _setsWonCount() {
    if (_wo && _woWinner != null) {
      return _woWinner == 'A' ? (2, 0) : (0, 2);
    }
    int aW = 0;
    int bW = 0;
    for (int s = 0; s < 3; s++) {
      final a = int.tryParse(_controllers[s][0].text.trim());
      final b = int.tryParse(_controllers[s][1].text.trim());
      if (a != null && b != null && setFinished(a, b)) {
        if (a > b) aW++;
        if (b > a) bW++;
      }
    }
    return (aW, bW);
  }

  void _save() {
    if (_wo && _woWinner != null) {
      final woSets = _woWinner == 'A'
          ? const [
              [21, 0],
              [21, 0],
            ]
          : const [
              [0, 21],
              [0, 21],
            ];
      Navigator.pop(context, _ScoreDialogResult(sets: woSets, wo: true));
      return;
    }

    final parsedSets = <List<int>>[];
    for (final pair in _controllers) {
      final aTxt = pair[0].text.trim();
      final bTxt = pair[1].text.trim();
      if (aTxt.isEmpty && bTxt.isEmpty) continue;
      final aScore = int.tryParse(aTxt);
      final bScore = int.tryParse(bTxt);
      if (aScore == null || bScore == null || aScore < 0 || bScore < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lütfen geçerli set skorları girin.')),
        );
        return;
      }
      parsedSets.add([aScore, bScore]);
    }

    if (parsedSets.isEmpty) {
      Navigator.pop(context, const _ScoreDialogResult(cleared: true));
      return;
    }

    Navigator.pop(context, _ScoreDialogResult(sets: parsedSets, wo: false));
  }

  Widget _buildLivePlayerBox({
    required String label,
    required String badge,
    required String sideKey,
    required int sideIdx,
    required Color accentColor,
    required bool isLeading,
    required bool isMobile,
  }) {
    final cs = Theme.of(context).colorScheme;
    final currentScore = _valOf(_activeSet, sideIdx);
    final isWoSelected = _wo && _woWinner == sideKey;

    return Expanded(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              color: (isLeading || isWoSelected)
                  ? accentColor.withOpacity(0.10)
                  : cs.surfaceContainerHighest.withOpacity(0.35),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: (isLeading || isWoSelected)
                    ? accentColor.withOpacity(0.75)
                    : cs.outlineVariant,
                width: (isLeading || isWoSelected) ? 1.5 : 1,
              ),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '$currentScore',
                  style: TextStyle(
                    fontSize: isMobile ? 56 : 84,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      padding: EdgeInsets.zero,
                      iconSize: isMobile ? 18 : 15,
                      constraints: BoxConstraints.tightFor(
                        width: isMobile ? 34 : 28,
                        height: isMobile ? 34 : 28,
                      ),
                      onPressed: () => _stepScore(_activeSet, sideIdx, -1),
                      icon: const Icon(Icons.remove_rounded),
                      tooltip: '1 Azalt',
                    ),
                    const SizedBox(width: 10),
                    IconButton.filled(
                      padding: EdgeInsets.zero,
                      iconSize: isMobile ? 18 : 15,
                      constraints: BoxConstraints.tightFor(
                        width: isMobile ? 34 : 28,
                        height: isMobile ? 34 : 28,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => _stepScore(_activeSet, sideIdx, 1),
                      icon: const Icon(Icons.add_rounded),
                      tooltip: '1 Artır',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _toggleWalkover(sideKey, !isWoSelected),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: isWoSelected,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      activeColor: accentColor,
                      onChanged: (v) => _toggleWalkover(sideKey, v ?? false),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Hükmen Galip',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: isWoSelected ? FontWeight.bold : FontWeight.w600,
                        color: isWoSelected ? accentColor : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (setsA, setsB) = _setsWonCount();
    const colorA = Color(0xFF00796B);
    const colorB = Color(0xFF1565C0);
    final mq = MediaQuery.of(context);
    final isMobile = mq.size.width < 600;
    final dlgW = (mq.size.width - (isMobile ? 24 : 48)).clamp(290.0, 520.0);

    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      contentPadding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      title: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: cs.primaryContainer,
            child: Icon(Icons.scoreboard_outlined, size: 18, color: cs.primary),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Maç #${widget.matchNo} • Skor',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withOpacity(0.7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Set: $setsA - $setsB',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: cs.primary,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: dlgW,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment<int>(value: 0, label: Text('1. Set')),
                  ButtonSegment<int>(value: 1, label: Text('2. Set')),
                  ButtonSegment<int>(value: 2, label: Text('3. Set')),
                ],
                selected: {_activeSet},
                onSelectionChanged: (sel) => setState(() => _activeSet = sel.first),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLivePlayerBox(
                    label: widget.sideALabel,
                    badge: 'TARAF A',
                    sideKey: 'A',
                    sideIdx: 0,
                    accentColor: colorA,
                    isLeading: _valOf(_activeSet, 0) > _valOf(_activeSet, 1),
                    isMobile: isMobile,
                  ),
                  Padding(
                    padding: EdgeInsets.only(left: 6, right: 6, top: isMobile ? 54 : 68),
                    child: const Text(
                      ':',
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
                    ),
                  ),
                  _buildLivePlayerBox(
                    label: widget.sideBLabel,
                    badge: 'TARAF B',
                    sideKey: 'B',
                    sideIdx: 1,
                    accentColor: colorB,
                    isLeading: _valOf(_activeSet, 1) > _valOf(_activeSet, 0),
                    isMobile: isMobile,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Hızlı Rakam Girişi (Tüm Setler)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
              const SizedBox(height: 6),
              for (int s = 0; s < 3; s++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() => _activeSet = s),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: _activeSet == s
                            ? cs.primaryContainer.withOpacity(0.35)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _activeSet == s
                              ? cs.primary.withOpacity(0.5)
                              : cs.outlineVariant.withOpacity(0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 52,
                            child: Text(
                              '${s + 1}. Set',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _activeSet == s ? cs.primary : null,
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              inputFormatters: [TrUpperCaseFormatter()],
                              controller: _controllers[s][0],
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              onTap: () => setState(() => _activeSet = s),
                              onChanged: (_) => setState(() {
                                _wo = false;
                                _woWinner = null;
                              }),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 7),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text('-', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          Expanded(
                            child: TextField(
                              inputFormatters: [TrUpperCaseFormatter()],
                              controller: _controllers[s][1],
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              onTap: () => setState(() => _activeSet = s),
                              onChanged: (_) => setState(() {
                                _wo = false;
                                _woWinner = null;
                              }),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(vertical: 7),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _clearAllScores,
          child: const Text('Temizle'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: const Text('Kaydet'),
        ),
      ],
    );
  }
}
