import 'package:flutter/material.dart';
import '../../core/badminton_core.dart';
import '../../core/school_sports_mode.dart';
import '../../core/group_16_support.dart';
import '../../core/pdf_service.dart';
import '../../core/tr_upper_formatter.dart';
import '../ui_template_shell.dart';

class InfoTab extends StatefulWidget {
  final Tournament tournament;
  final Map<String, Tournament>? allTournaments;
  final VoidCallback onChanged;
  final ValueChanged<Map<String, String>> onSharedInfoChanged;
  final VoidCallback? onOpenAllResults;
  final VoidCallback? onExportBackup;
  final VoidCallback? onImportBackup;
  final VoidCallback? onResetAll;

  const InfoTab({
    super.key,
    required this.tournament,
    this.allTournaments,
    required this.onChanged,
    required this.onSharedInfoChanged,
    this.onOpenAllResults,
    this.onExportBackup,
    this.onImportBackup,
    this.onResetAll,
    this.mode = TournamentMode.ilBirinciligi,
  });

  final TournamentMode mode;

  @override
  State<InfoTab> createState() => _InfoTabState();
}

class _InfoTabState extends State<InfoTab> {
  late final TextEditingController _kapsamCtrl;
  late final TextEditingController _adCtrl;
  late final TextEditingController _tarihCtrl;
  late final TextEditingController _yerCtrl;
  late final TextEditingController _bashakemCtrl;

  @override
  void initState() {
    super.initState();
    _kapsamCtrl = TextEditingController();
    _adCtrl = TextEditingController();
    _tarihCtrl = TextEditingController();
    _yerCtrl = TextEditingController();
    _bashakemCtrl = TextEditingController();
    _syncFromModel();
  }

  @override
  void didUpdateWidget(covariant InfoTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tournament.category != widget.tournament.category ||
        oldWidget.mode != widget.mode) {
      _syncFromModel();
    }
  }

  void _syncFromModel() {
    const defaultKapsam = 'TÜRKİYE BADMİNTON FEDERASYONU';
    final i = widget.tournament.info;
    if ((i['kapsam'] ?? '').trim().isEmpty) {
      i['kapsam'] = defaultKapsam;
    }
    _kapsamCtrl.text = i['kapsam'] ?? defaultKapsam;

    final defaultAd = widget.mode.defaultTournamentName;
    final currentAd = (i['ad'] ?? '').trim();
    if (defaultAd.isNotEmpty &&
        (currentAd.isEmpty ||
            (widget.mode == TournamentMode.okulSporlari &&
                currentAd == 'OKUL SPORLARI LİGİ'))) {
      i['ad'] = defaultAd;
    }
    _adCtrl.text = i['ad'] ?? '';
    _tarihCtrl.text = i['tarih'] ?? '';
    _yerCtrl.text = i['yer'] ?? '';
    _bashakemCtrl.text = i['bashakem'] ?? '';
  }

  Map<String, String> _currentSharedInfoMap() => {
        'kapsam': trUpper(_kapsamCtrl.text.trim()),
        'ad': trUpper(_adCtrl.text.trim()),
        'tarih': trUpper(_tarihCtrl.text.trim()),
        'yer': trUpper(_yerCtrl.text.trim()),
        'bashakem': trUpper(_bashakemCtrl.text.trim()),
      };

  /// Kullanici "Bilgileri Kaydet"e basmadan baska kategoriye gecse bile
  /// yazilanlarin silinmemesi icin her degisiklikte tum kategorilere anlik isler.
  void _syncToModelLive({bool notifyParent = true}) {
    final shared = _currentSharedInfoMap();
    widget.tournament.info.addAll(shared);
    if (widget.allTournaments != null) {
      for (final item in widget.allTournaments!.values) {
        item.info.addAll(shared);
      }
    }
    if (notifyParent && mounted) {
      widget.onChanged();
    }
  }

  void _saveInfo({bool showFeedback = true}) {
    final shared = _currentSharedInfoMap();
    _syncToModelLive();
    widget.onSharedInfoChanged(shared);
    if (showFeedback && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Turnuva bilgileri tüm kategoriler için kaydedildi.')),
      );
    }
  }

  Future<void> _changeConfig(int newGroups, int newSize) async {
    final t = widget.tournament;
    final bool isSchool = widget.mode.isTeamMode;
    final clampedSize = isSchool ? newSize.clamp(1, 8) : newSize.clamp(kMinSize, kMaxSize);
    if (newGroups == t.nGroups && clampedSize == t.groupSize) return;
    newSize = clampedSize;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Grup Yapısı Değişsin mi?'),
        content: Text(
          newGroups == 1
              ? 'Yeni yapı: Lig Usulü (Tek Grup) x $newSize ${isSchool ? 'takım' : (t.isDoubles ? 'çift sporcu' : 'sporcu')}.\n'
                'Bu kategorideki mevcut maç skorları sıfırlanacaktır (${isSchool ? 'takım listesi' : 'oyuncu listesi'} korunur).'
              : 'Yeni yapı: $newGroups grup x $newSize ${isSchool ? 'takım' : (t.isDoubles ? 'çift sporcu' : 'sporcu')}.\n'
                'Bu kategorideki mevcut maç skorları sıfırlanacaktır (${isSchool ? 'takım listesi' : 'oyuncu listesi'} korunur).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Uygula')),
        ],
      ),
    );
    if (ok == true) {
      t.setConfig(newGroups, newSize);
      widget.onChanged();
    }
  }

  Future<void> _openEditableResultsDialog() async {
    final allMap = widget.allTournaments;
    if (allMap == null || allMap.isEmpty) {
      widget.onOpenAllResults?.call();
      return;
    }

    final orderedKeys = PdfService.resultCategoryOrderFor(allMap);

    final sampleInfo = widget.tournament.info;
    final kurumCtrl = TextEditingController(
      text: 'BURSA GENÇLİK VE SPOR İL MÜDÜRLÜĞÜNE',
    );
    final girisCtrl = TextEditingController(
      text: PdfService.buildOfficialIntroSentence(sampleInfo),
    );
    final bashakemCtrl = TextEditingController(
      text: (sampleInfo['bashakem'] ?? '').trim(),
    );

    final Map<String, List<List<String>>> working = {
      for (final cat in orderedKeys)
        cat: PdfService.autoRowsForCategory(allMap[cat] ?? Tournament(category: cat))
            .map((r) => [r[0], r[1]])
            .toList(),
    };

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          return AlertDialog(
            title: const Text('Müsabaka Sonuç Listesi — Düzenle ve Yazdır'),
            content: SizedBox(
              width: 740,
              height: 560,
              child: ListView(
                children: [
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Üst Turnuva Bilgileri ve Başlık Metni',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  setDlg(() {
                                    kurumCtrl.text = 'BURSA GENÇLİK VE SPOR İL MÜDÜRLÜĞÜNE';
                                    girisCtrl.text = PdfService.buildOfficialIntroSentence(sampleInfo);
                                    bashakemCtrl.text = (sampleInfo['bashakem'] ?? '').trim();
                                  });
                                },
                                icon: const Icon(Icons.auto_fix_high, size: 16),
                                label: const Text('Künyeden Otomatik Doldur'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: kurumCtrl,
                            inputFormatters: [TrUpperCaseFormatter()],
                            decoration: const InputDecoration(
                              labelText: 'Üst Kurum Başlığı (Örn: BURSA GENÇLİK VE SPOR İL MÜDÜRLÜĞÜNE)',
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                            controller: girisCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Turnuva İsim, Tarih ve Salon Giriş Metni',
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: bashakemCtrl,
                            inputFormatters: [TrUpperCaseFormatter()],
                            decoration: const InputDecoration(
                              labelText: 'Alt Turnuva Başhakemi Adı',
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text(
                    'Netleşen sonuçlar otomatik listelenir. Elle düzeltmek, eklemek veya çıkarmak istediğiniz satırları doğrudan düzenleyebilirsiniz.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  for (final cat in orderedKeys) ...[
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  cat,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                Row(
                                  children: [
                                    TextButton.icon(
                                      onPressed: () {
                                        setDlg(() {
                                          working[cat] = PdfService.autoRowsForCategory(
                                            allMap[cat] ?? Tournament(category: cat),
                                          ).map((r) => [r[0], r[1]]).toList();
                                        });
                                      },
                                      icon: const Icon(Icons.refresh, size: 16),
                                      label: const Text('Otomatik Al'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () {
                                        setDlg(() {
                                          final nextNo = '${working[cat]!.length + 1}';
                                          working[cat]!.add([nextNo, '']);
                                        });
                                      },
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('Satır Ekle'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            for (int i = 0; i < working[cat]!.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 66,
                                      child: TextFormField(
                                        initialValue: working[cat]![i][0],
                                        textAlign: TextAlign.center,
                                        inputFormatters: [TrUpperCaseFormatter()],
                                        decoration: const InputDecoration(
                                          labelText: 'Sıra',
                                          isDense: true,
                                        ),
                                        onChanged: (v) => working[cat]![i][0] = trUpper(v),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextFormField(
                                        initialValue: working[cat]![i][1],
                                        inputFormatters: [TrUpperCaseFormatter()],
                                        decoration: InputDecoration(
                                          labelText: widget.mode.isTeamMode ? 'Okul / Takım Adı' : 'Sporcu / Kulüp',
                                          isDense: true,
                                        ),
                                        onChanged: (v) => working[cat]![i][1] = trUpper(v),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Satırı Sil',
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () {
                                        setDlg(() => working[cat]!.removeAt(i));
                                      },
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Kapat'),
              ),
              FilledButton.icon(
                onPressed: () {
                  final customHeader = {
                    'kapsam': trUpper(kurumCtrl.text.trim()),
                    'giris': girisCtrl.text.trim(),
                    'bashakem': trUpper(bashakemCtrl.text.trim()),
                  };
                  Navigator.pop(ctx);
                  PdfService.previewAllResults(
                    context,
                    allMap,
                    manualOverrides: working,
                    headerOverride: customHeader,
                  );
                },
                icon: const Icon(Icons.print),
                label: const Text('Önizle / Yazdır'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _fmtDateDdMmYyyy(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd.$mm.${d.year}';
  }

  String _formatSelectedDates(Set<DateTime> selected) {
    if (selected.isEmpty) return '';
    final sorted = selected.toList()..sort();
    // Tek blok halinde ardisik gunler secildiyse "GG.AA.YYYY - GG.AA.YYYY" seklinde yaz,
    // aksi halde secili tum gunleri sirasiyla virgulle ayirarak yaz.
    bool consecutive = true;
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i].difference(sorted[i - 1]).inDays != 1) {
        consecutive = false;
        break;
      }
    }
    if (sorted.length >= 2 && consecutive) {
      return '${_fmtDateDdMmYyyy(sorted.first)} - ${_fmtDateDdMmYyyy(sorted.last)}';
    }
    return sorted.map(_fmtDateDdMmYyyy).join(', ');
  }

  Set<DateTime> _parseInitialDatesFromText(String raw) {
    final out = <DateTime>{};
    final matches = RegExp(r'(\d{1,2})[./-](\d{1,2})[./-](\d{4})').allMatches(raw);
    for (final m in matches) {
      final day = int.tryParse(m.group(1) ?? '');
      final month = int.tryParse(m.group(2) ?? '');
      final year = int.tryParse(m.group(3) ?? '');
      if (day != null && month != null && year != null && month >= 1 && month <= 12) {
        final maxD = DateTime(year, month + 1, 0).day;
        if (day >= 1 && day <= maxD) {
          out.add(DateTime(year, month, day));
        }
      }
    }
    return out;
  }

  Future<void> _openMultiDateCalendarDialog() async {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedDates = _parseInitialDatesFromText(_tarihCtrl.text);
    final seedDate = selectedDates.isNotEmpty ? selectedDates.first : DateTime.now();
    DateTime displayMonth = DateTime(seedDate.year, seedDate.month, 1);

    const monthNames = <String>[
      'OCAK', 'ŞUBAT', 'MART', 'NİSAN', 'MAYIS', 'HAZİRAN',
      'TEMMUZ', 'AĞUSTOS', 'EYLÜL', 'EKİM', 'KASIM', 'ARALIK',
    ];
    const weekDays = <String>['PZT', 'SAL', 'ÇAR', 'PER', 'CUM', 'CMT', 'PAZ'];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (innerCtx, setDlg) {
          final daysInMonth = DateTime(displayMonth.year, displayMonth.month + 1, 0).day;
          final leadingEmpty = (displayMonth.weekday - 1).clamp(0, 6);
          final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;
          final now = DateTime.now();

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            clipBehavior: Clip.antiAlias,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480, maxHeight: 580),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Ust Gradyan Baslik Bandi
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 16, 18, 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? [
                                cs.primaryContainer.withOpacity(0.85),
                                cs.surfaceContainerHighest,
                              ]
                            : [
                                cs.primary,
                                cs.primary.withOpacity(0.82),
                              ],
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: isDark
                                ? cs.primary.withOpacity(0.22)
                                : Colors.white.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? cs.primary.withOpacity(0.45)
                                  : Colors.white.withOpacity(0.35),
                            ),
                          ),
                          child: Icon(
                            Icons.calendar_month_rounded,
                            color: isDark ? cs.primary : Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Maç Günlerini Seçin',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 17.5,
                                  color: isDark ? cs.onSurface : Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'MÜSABAKA TARİHLERİNİ SEÇMEK İÇİN TIKLAYINIZ',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: isDark
                                      ? cs.onSurfaceVariant
                                      : Colors.white.withOpacity(0.92),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: isDark
                                ? cs.primary.withOpacity(0.22)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${selectedDates.length} Gün',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              color: isDark ? cs.primary : cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Kaydirilabilir Takvim Govdesi
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Ay ve Yil Gezinme Kontrolu
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest.withOpacity(0.45),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: cs.outlineVariant.withOpacity(0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton.filledTonal(
                                  tooltip: 'Önceki Ay',
                                  onPressed: () => setDlg(() {
                                    displayMonth = DateTime(displayMonth.year, displayMonth.month - 1, 1);
                                  }),
                                  icon: const Icon(Icons.chevron_left_rounded),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => setDlg(() {
                                    displayMonth = DateTime(now.year, now.month, 1);
                                  }),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    child: Column(
                                      children: [
                                        Text(
                                          '${monthNames[displayMonth.month - 1]} ${displayMonth.year}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15.5,
                                            letterSpacing: 0.7,
                                          ),
                                        ),
                                        Text(
                                          'Bu aya dönmek için dokunun',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton.filledTonal(
                                  tooltip: 'Sonraki Ay',
                                  onPressed: () => setDlg(() {
                                    displayMonth = DateTime(displayMonth.year, displayMonth.month + 1, 1);
                                  }),
                                  icon: const Icon(Icons.chevron_right_rounded),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Haftanin Gunleri Basliklari
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                for (int wd = 0; wd < 7; wd++)
                                  Expanded(
                                    child: Center(
                                      child: Text(
                                        weekDays[wd],
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                          color: wd >= 5 ? cs.primary : cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Takvim Gun Izgarasi
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: totalCells,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                              childAspectRatio: 1.12,
                            ),
                            itemBuilder: (_, cellIdx) {
                              final dayNum = cellIdx - leadingEmpty + 1;
                              if (dayNum < 1 || dayNum > daysInMonth) {
                                return const SizedBox.shrink();
                              }
                              final cellDate = DateTime(displayMonth.year, displayMonth.month, dayNum);
                              final isSelected = selectedDates.contains(cellDate);
                              final isToday = now.year == cellDate.year &&
                                  now.month == cellDate.month &&
                                  now.day == cellDate.day;
                              final isWeekend = cellDate.weekday == DateTime.saturday ||
                                  cellDate.weekday == DateTime.sunday;

                              return Material(
                                color: isSelected
                                    ? cs.primary
                                    : (isToday
                                        ? cs.primaryContainer.withOpacity(0.55)
                                        : (isWeekend
                                            ? cs.surfaceContainerHighest.withOpacity(0.45)
                                            : cs.surfaceContainerHighest.withOpacity(0.24))),
                                borderRadius: BorderRadius.circular(14),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => setDlg(() {
                                    if (isSelected) {
                                      selectedDates.remove(cellDate);
                                    } else {
                                      selectedDates.add(cellDate);
                                    }
                                  }),
                                  child: Container(
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isSelected
                                            ? cs.primary
                                            : (isToday
                                                ? cs.primary
                                                : cs.outlineVariant.withOpacity(0.45)),
                                        width: (isSelected || isToday) ? 1.6 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '$dayNum',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13.5,
                                            color: isSelected
                                                ? cs.onPrimary
                                                : (isToday
                                                    ? cs.primary
                                                    : (isWeekend ? cs.primary.withOpacity(0.85) : cs.onSurface)),
                                          ),
                                        ),
                                        if (isSelected)
                                          Container(
                                            margin: const EdgeInsets.only(top: 2),
                                            width: 6,
                                            height: 6,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: cs.onPrimary,
                                            ),
                                          )
                                        else if (isToday)
                                          Container(
                                            margin: const EdgeInsets.only(top: 2),
                                            width: 5,
                                            height: 5,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: cs.primary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  // Alt Aksiyon Cubugu
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('İptal'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () => Navigator.pop(ctx, true),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Tarih Kutusuna İşle'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (confirmed == true) {
      final formatted = _formatSelectedDates(selectedDates);
      setState(() => _tarihCtrl.text = formatted);
      _saveInfo(showFeedback: false);
      widget.tournament.info['tarih'] = formatted;
      widget.onChanged();
    }
  }

  @override
  void dispose() {
    _syncToModelLive(notifyParent: false);
    _kapsamCtrl.dispose();
    _adCtrl.dispose();
    _tarihCtrl.dispose();
    _yerCtrl.dispose();
    _bashakemCtrl.dispose();
    super.dispose();
  }

  Widget _buildDargSectionBanner({
    required UiTemplateSpec spec,
    required IconData icon,
    required Color iconBg,
    required Color iconFg,
    required Color borderColor,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: spec.subPanelColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(spec.cardRadius)),
        border: Border(
          bottom: BorderSide(color: spec.borderColor),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Icon(icon, size: 19, color: iconFg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: spec.textPrimaryColor,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: spec.textMutedColor,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildDargCard({
    required UiTemplateSpec spec,
    required Widget header,
    required Widget body,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(spec.cardRadius),
        border: Border.all(color: spec.borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(spec.forceDark ? 0.25 : 0.035),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: spec.surfaceColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(spec.cardRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            Padding(
              padding: const EdgeInsets.all(16),
              child: body,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tournament;
    final spec = AppUiTemplates.active;
    final isDarg = spec.id != 'classic';

    final kunyeBody = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isDarg) ...[
          Text(
            'Turnuva Künyesi',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          inputFormatters: [TrUpperCaseFormatter()],
          controller: _kapsamCtrl,
          onChanged: (_) => _syncToModelLive(),
          decoration: const InputDecoration(
            labelText: 'Federasyon / Kapsam',
            prefixIcon: Icon(Icons.account_balance_rounded, size: 19),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          inputFormatters: [TrUpperCaseFormatter()],
          controller: _adCtrl,
          onChanged: (_) => _syncToModelLive(),
          decoration: const InputDecoration(
            labelText: 'Turnuva Adı',
            prefixIcon: Icon(Icons.emoji_events_rounded, size: 19),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                controller: _tarihCtrl,
                readOnly: true,
                onTap: _openMultiDateCalendarDialog,
                decoration: InputDecoration(
                  labelText: 'Tarih (Birden Fazla Gün Seç)',
                  hintText: 'Takvimi açmak için tıklayın',
                  prefixIcon: const Icon(Icons.calendar_month_rounded),
                  suffixIcon: IconButton(
                    tooltip: 'Tarihleri Temizle',
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () {
                      setState(() => _tarihCtrl.clear());
                      _saveInfo(showFeedback: false);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                inputFormatters: [TrUpperCaseFormatter()],
                controller: _bashakemCtrl,
                onChanged: (_) => _syncToModelLive(),
                decoration: const InputDecoration(
                  labelText: 'Başhakem',
                  prefixIcon: Icon(Icons.gavel_rounded, size: 19),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          inputFormatters: [TrUpperCaseFormatter()],
          controller: _yerCtrl,
          onChanged: (_) => _syncToModelLive(),
          decoration: const InputDecoration(
            labelText: 'Spor Salonu / Yer',
            prefixIcon: Icon(Icons.location_on_rounded, size: 19),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          children: [
            if (widget.allTournaments != null || widget.onOpenAllResults != null)
              FilledButton.icon(
                style: isDarg
                    ? FilledButton.styleFrom(
                        backgroundColor: spec.primaryColor,
                        foregroundColor: Colors.white,
                      )
                    : null,
                onPressed: widget.allTournaments != null
                    ? _openEditableResultsDialog
                    : widget.onOpenAllResults,
                icon: const Icon(Icons.emoji_events_outlined),
                label: const Text('Müsabaka Sonuç Listesi'),
              ),
            FilledButton.icon(
              style: isDarg
                  ? FilledButton.styleFrom(
                      backgroundColor: spec.primaryButtonBg,
                      foregroundColor: spec.primaryButtonFg,
                    )
                  : null,
              onPressed: _saveInfo,
              icon: const Icon(Icons.save),
              label: const Text('Bilgileri Kaydet'),
            ),
          ],
        ),
      ],
    );

    final structureBody = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isDarg) ...[
          Text(
            'Grup ve Eleme Yapısı (${t.category})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDarg ? spec.softTintBg : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: isDarg
                ? Border.all(color: spec.softTintBorder)
                : null,
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: isDarg ? spec.secondaryButtonFg : Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.structureText(),
                  style: TextStyle(
                    fontWeight: isDarg ? FontWeight.w700 : FontWeight.w500,
                    color: isDarg ? spec.secondaryButtonFg : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 235,
              child: DropdownButtonFormField<int>(
                value: t.nGroups.clamp(kMinGroups, Group16Support.maxGroups),
                decoration: const InputDecoration(labelText: 'Turnuva / Grup Yapısı'),
                items: [
                  for (int g = kMinGroups; g <= Group16Support.maxGroups; g++)
                    DropdownMenuItem(
                      value: g,
                      child: Text(Group16Support.rangeLabel(g)),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) _changeConfig(v, t.groupSize);
                },
              ),
            ),
            Builder(
              builder: (ctx) {
                final bool isSchool = widget.mode.isTeamMode;
                final int minVal = isSchool ? 1 : kMinSize;
                final int maxVal = isSchool ? 8 : kMaxSize;
                final int safeVal = t.groupSize.clamp(minVal, maxVal);
                return SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<int>(
                    value: safeVal,
                    decoration: InputDecoration(
                      labelText: isSchool
                          ? 'Grup Başı Takım'
                          : (t.isDoubles ? 'Grup Başı Çift Sporcu' : 'Grup Başı Sporcu'),
                    ),
                    items: [
                      for (int s = minVal; s <= maxVal; s++)
                        DropdownMenuItem(
                          value: s,
                          child: Text(
                            isSchool
                                ? '$s Takım'
                                : (t.isDoubles ? '$s Çift Sporcu' : '$s Sporcu'),
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) _changeConfig(t.nGroups, v);
                    },
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          activeColor: isDarg ? spec.primaryButtonBg : null,
          value: t.sharedThirds,
          title: Text(
            '3./4.lük Maçı Yerine İki Üçüncülük (3. / 3.) Belirle',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: isDarg ? spec.textPrimaryColor : null,
            ),
          ),
          subtitle: Text(
            t.isLeague
                ? (widget.mode.isTeamMode
                    ? 'Açıkken lig sıralamasındaki 3. ve 4. okul takımı ortak 3. kabul edilir ve ikisi de 3. bronz madalya alır.'
                    : 'Açıkken lig sıralamasındaki 3. ve 4. sporcu ortak 3. kabul edilir ve ikisi de 3. bronz madalya alır.')
                : (widget.mode.isTeamMode
                    ? 'Açıkken yarı finalde elenen iki okul takımı da ortak 3. kabul edilir ve ikisi de 3. bronz madalya alır.'
                    : 'Açıkken yarı finalde elenen iki sporcu da ortak 3. kabul edilir ve ikisi de 3. bronz madalya alır.'),
            style: TextStyle(color: isDarg ? spec.textMutedColor : null),
          ),
          onChanged: (v) {
            final rosterSnapshot = [
              for (final p in t.players)
                PlayerEntry(
                  kura: p.kura,
                  ad: p.ad,
                  kulup: p.kulup,
                  antrenor: p.antrenor,
                ),
            ];
            t.setConfig(t.nGroups, t.groupSize, newSharedThirds: v, clearMatches: false);
            final byCode = {for (final p in rosterSnapshot) p.kura: p};
            for (final slot in t.players) {
              final prev = byCode[slot.kura];
              if (prev != null) {
                slot.ad = prev.ad;
                slot.kulup = prev.kulup;
                slot.antrenor = prev.antrenor;
              }
            }
            widget.onChanged();
            setState(() {});
          },
        ),
      ],
    );

    final backupBody = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isDarg) ...[
          Text(
            'Yedekleme (Save) ve Sıfırlama',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          'Tüm kategoriler, sporcu havuzları, maç skorları ve hakem bilgilerini tek bir yedek dosyasına kaydedebilir, geri yükleyebilir veya yeni turnuva için sıfırlayabilirsiniz.',
          style: TextStyle(
            fontSize: 12.5,
            color: isDarg ? spec.textMutedColor : Theme.of(context).textTheme.bodySmall?.color,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (widget.onExportBackup != null)
              FilledButton.icon(
                style: isDarg
                    ? FilledButton.styleFrom(
                        backgroundColor: spec.primaryButtonBg,
                        foregroundColor: spec.primaryButtonFg,
                      )
                    : null,
                onPressed: widget.onExportBackup,
                icon: const Icon(Icons.save_alt),
                label: const Text('Tüm Ayarları Kaydet (Save)'),
              ),
            if (widget.onImportBackup != null)
              OutlinedButton.icon(
                style: isDarg
                    ? OutlinedButton.styleFrom(
                        foregroundColor: spec.secondaryButtonFg,
                        side: BorderSide(color: spec.softTintBorder, width: 1.3),
                        backgroundColor: spec.softTintBg,
                      )
                    : null,
                onPressed: widget.onImportBackup,
                icon: const Icon(Icons.file_open_outlined),
                label: const Text('Yedek Dosyası Yükle'),
              ),
            if (widget.onResetAll != null)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade400),
                ),
                onPressed: widget.onResetAll,
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text('Tüm Bilgileri Sıfırla'),
              ),
          ],
        ),
      ],
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isDarg)
          _buildDargCard(
            spec: spec,
            header: _buildDargSectionBanner(
              spec: spec,
              icon: Icons.assignment_turned_in_rounded,
              iconBg: spec.softTintBg,
              iconFg: spec.primaryButtonBg,
              borderColor: spec.softTintBorder,
              title: 'Turnuva Künyesi',
              subtitle: 'Federasyon, turnuva adı, tarih, başhakem ve salon bilgileri',
            ),
            body: kunyeBody,
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: kunyeBody,
            ),
          ),
        const SizedBox(height: 14),
        if (isDarg)
          _buildDargCard(
            spec: spec,
            header: _buildDargSectionBanner(
              spec: spec,
              icon: Icons.account_tree_rounded,
              iconBg: spec.softTintBg,
              iconFg: spec.primaryButtonBg,
              borderColor: spec.softTintBorder,
              title: 'Grup ve Eleme Yapısı (${t.category})',
              subtitle: 'Grup sayısı, sporcu/takım kapasitesi ve üçüncülük kuralı',
            ),
            body: structureBody,
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: structureBody,
            ),
          ),
        if (widget.mode.isTeamMode) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Builder(
                builder: (ctx) {
                  final bool is21 = (t.info['okul_set_sayisi'] ?? widget.mode.defaultSetPoints).trim() == '21';
                  return SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: is21,
                    title: Text(
                      is21
                          ? 'Set Galibiyet Sayısı: 21 Sayı'
                          : 'Set Galibiyet Sayısı: 15 Sayı',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      is21
                          ? '${widget.mode == TournamentMode.anadoluYildizlarLigi ? 'Anadolu Yıldızlar Ligi' : 'Okul Sporları'} alt maç setleri 21 sayı üzerinden (2 sayı fark, maks. 30) değerlendirilir. 15 sayı için modu kapatın.'
                          : '${widget.mode == TournamentMode.anadoluYildizlarLigi ? 'Anadolu Yıldızlar Ligi' : 'Okul Sporları'} alt maç setleri 15 sayı üzerinden (2 sayı fark, maks. 21) değerlendirilir. 21 sayı için modu açın.',
                    ),
                    onChanged: (v) {
                      final nextVal = v ? '21' : '15';
                      final targetMap = widget.allTournaments;
                      if (targetMap != null && targetMap.isNotEmpty) {
                        for (final item in targetMap.values) {
                          item.info['okul_set_sayisi'] = nextVal;
                        }
                      } else {
                        t.info['okul_set_sayisi'] = nextVal;
                      }
                      widget.onChanged();
                      setState(() {});
                    },
                  );
                },
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (isDarg)
          _buildDargCard(
            spec: spec,
            header: _buildDargSectionBanner(
              spec: spec,
              icon: Icons.backup_rounded,
              iconBg: spec.softTintBg,
              iconFg: spec.primaryButtonBg,
              borderColor: spec.softTintBorder,
              title: 'Yedekleme (Save) ve Sıfırlama',
              subtitle: 'Tam yedek alma, yedek geri yükleme ve turnuva sıfırlama',
            ),
            body: backupBody,
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: backupBody,
            ),
          ),
      ],
    );
  }
}
