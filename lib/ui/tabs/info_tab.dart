import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/badminton_core.dart';
import '../../core/school_sports_mode.dart';
import '../../core/group_16_support.dart';
import '../../core/pdf_service.dart';
import '../../core/tr_upper_formatter.dart';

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

  String _applyFieldCasing(String raw) {
    return Platform.isIOS
        ? formatTextForPlatform(raw.trim())
        : trUpper(raw.trim());
  }

  void _syncFromModel() {
    const defaultKapsam = 'TÜRKİYE BADMİNTON FEDERASYONU';
    final i = widget.tournament.info;
    if ((i['kapsam'] ?? '').trim().isEmpty) {
      i['kapsam'] = defaultKapsam;
    }
    _kapsamCtrl.text = Platform.isIOS
        ? formatTextForPlatform(i['kapsam'] ?? defaultKapsam)
        : (i['kapsam'] ?? defaultKapsam);

    final defaultAd = widget.mode.defaultTournamentName;
    final currentAd = (i['ad'] ?? '').trim();
    if (defaultAd.isNotEmpty &&
        (currentAd.isEmpty ||
            (widget.mode == TournamentMode.okulSporlari &&
                currentAd == 'OKUL SPORLARI LİGİ'))) {
      i['ad'] = defaultAd;
    }
    _adCtrl.text = Platform.isIOS
        ? formatTextForPlatform(i['ad'] ?? '')
        : (i['ad'] ?? '');
    _tarihCtrl.text = i['tarih'] ?? '';
    _yerCtrl.text = Platform.isIOS
        ? formatTextForPlatform(i['yer'] ?? '')
        : (i['yer'] ?? '');
    _bashakemCtrl.text = Platform.isIOS
        ? formatTextForPlatform(i['bashakem'] ?? '')
        : (i['bashakem'] ?? '');
  }

  Map<String, String> _currentSharedInfoMap() => {
        'kapsam': _applyFieldCasing(_kapsamCtrl.text),
        'ad': _applyFieldCasing(_adCtrl.text),
        'tarih': trUpper(_tarihCtrl.text.trim()),
        'yer': _applyFieldCasing(_yerCtrl.text),
        'bashakem': _applyFieldCasing(_bashakemCtrl.text),
      };

  void _syncToModelWithoutRebuild() {
    final shared = _currentSharedInfoMap();
    widget.tournament.info.addAll(shared);
    if (widget.allTournaments != null) {
      for (final item in widget.allTournaments!.values) {
        item.info.addAll(shared);
      }
    }
  }

  void _syncToModelLive() {
    _syncToModelWithoutRebuild();
    widget.onChanged();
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
      text: _applyFieldCasing('BURSA GENÇLİK VE SPOR İL MÜDÜRLÜĞÜNE'),
    );
    final girisCtrl = TextEditingController(
      text: _applyFieldCasing(PdfService.buildOfficialIntroSentence(sampleInfo)),
    );
    final bashakemCtrl = TextEditingController(
      text: _applyFieldCasing((sampleInfo['bashakem'] ?? '').trim()),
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
          final mq = MediaQuery.of(ctx);
          final isMobile = mq.size.width < 680;
          final dlgW = (mq.size.width - (isMobile ? 20 : 48)).clamp(290.0, 740.0);
          final dlgH = (mq.size.height - (isMobile ? 150 : 180)).clamp(320.0, 560.0);

          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 24, vertical: 14),
            title: const Text('Müsabaka Sonuç Listesi', style: TextStyle(fontSize: 16)),
            content: SizedBox(
              width: dlgW,
              height: dlgH,
              child: ListView(
                children: [
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Text(
                                'Üst Turnuva Bilgileri',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  setDlg(() {
                                    kurumCtrl.text = _applyFieldCasing('BURSA GENÇLİK VE SPOR İL MÜDÜRLÜĞÜNE');
                                    girisCtrl.text = _applyFieldCasing(PdfService.buildOfficialIntroSentence(sampleInfo));
                                    bashakemCtrl.text = _applyFieldCasing((sampleInfo['bashakem'] ?? '').trim());
                                  });
                                },
                                icon: const Icon(Icons.auto_fix_high, size: 16),
                                label: const Text('Künyeden Doldur'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: kurumCtrl,
                            inputFormatters: [TrUpperCaseFormatter()],
                            decoration: const InputDecoration(
                              labelText: 'Üst Kurum Başlığı',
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
                  for (final cat in orderedKeys) ...[
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  cat,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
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
                                      label: const Text('Otomatik'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () {
                                        setDlg(() {
                                          final nextNo = '${working[cat]!.length + 1}';
                                          working[cat]!.add([nextNo, '']);
                                        });
                                      },
                                      icon: const Icon(Icons.add, size: 16),
                                      label: const Text('Ekle'),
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
                                      width: 54,
                                      child: TextFormField(
                                        initialValue: working[cat]![i][0],
                                        textAlign: TextAlign.center,
                                        inputFormatters: [TrUpperCaseFormatter()],
                                        decoration: const InputDecoration(
                                          labelText: 'Sıra',
                                          isDense: true,
                                        ),
                                        onChanged: (v) => working[cat]![i][0] = _applyFieldCasing(v),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: TextFormField(
                                        initialValue: working[cat]![i][1],
                                        inputFormatters: [TrUpperCaseFormatter()],
                                        decoration: InputDecoration(
                                          labelText: widget.mode.isTeamMode ? 'Okul / Takım' : 'Sporcu / Kulüp',
                                          isDense: true,
                                        ),
                                        onChanged: (v) => working[cat]![i][1] = _applyFieldCasing(v),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Satırı Sil',
                                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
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
                    'kapsam': _applyFieldCasing(kurumCtrl.text),
                    'giris': girisCtrl.text.trim(),
                    'bashakem': _applyFieldCasing(bashakemCtrl.text),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            clipBehavior: Clip.antiAlias,
            insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460, maxHeight: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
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
                        Icon(
                          Icons.calendar_month_rounded,
                          color: isDark ? cs.primary : Colors.white,
                          size: 24,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Maç Günlerini Seçin',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  color: isDark ? cs.onSurface : Colors.white,
                                ),
                              ),
                              Text(
                                'Birden fazla gün işaretleyebilirsiniz',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? cs.onSurfaceVariant
                                      : Colors.white.withOpacity(0.92),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isDark ? cs.primary.withOpacity(0.22) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${selectedDates.length} Gün',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 11.5,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest.withOpacity(0.45),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                IconButton(
                                  onPressed: () => setDlg(() {
                                    displayMonth = DateTime(displayMonth.year, displayMonth.month - 1, 1);
                                  }),
                                  icon: const Icon(Icons.chevron_left_rounded),
                                ),
                                InkWell(
                                  onTap: () => setDlg(() {
                                    displayMonth = DateTime(now.year, now.month, 1);
                                  }),
                                  child: Text(
                                    '${monthNames[displayMonth.month - 1]} ${displayMonth.year}',
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => setDlg(() {
                                    displayMonth = DateTime(displayMonth.year, displayMonth.month + 1, 1);
                                  }),
                                  icon: const Icon(Icons.chevron_right_rounded),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (int wd = 0; wd < 7; wd++)
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      weekDays[wd],
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                        color: wd >= 5 ? cs.primary : cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: totalCells,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 5,
                              crossAxisSpacing: 5,
                              childAspectRatio: 1.05,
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

                              return Material(
                                color: isSelected
                                    ? cs.primary
                                    : (isToday
                                        ? cs.primaryContainer.withOpacity(0.55)
                                        : cs.surfaceContainerHighest.withOpacity(0.28)),
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => setDlg(() {
                                    if (isSelected) {
                                      selectedDates.remove(cellDate);
                                    } else {
                                      selectedDates.add(cellDate);
                                    }
                                  }),
                                  child: Center(
                                    child: Text(
                                      '$dayNum',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                        color: isSelected
                                            ? cs.onPrimary
                                            : (isToday ? cs.primary : cs.onSurface),
                                      ),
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
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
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
                          label: const Text('Tarihi İşle'),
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
    _syncToModelLive();
    _kapsamCtrl.dispose();
    _adCtrl.dispose();
    _tarihCtrl.dispose();
    _yerCtrl.dispose();
    _bashakemCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tournament;
    final isMobile = MediaQuery.of(context).size.width < 600;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Turnuva Künyesi', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(
                  inputFormatters: [TrUpperCaseFormatter()],
                  controller: _kapsamCtrl,
                  onChanged: (_) => _syncToModelWithoutRebuild(),
                  decoration: const InputDecoration(labelText: 'Federasyon / Kapsam'),
                ),
                const SizedBox(height: 10),
                TextField(
                  inputFormatters: [TrUpperCaseFormatter()],
                  controller: _adCtrl,
                  onChanged: (_) => _syncToModelWithoutRebuild(),
                  decoration: const InputDecoration(labelText: 'Turnuva Adı'),
                ),
                const SizedBox(height: 10),
                if (isMobile) ...[
                  TextField(
                    inputFormatters: [TrUpperCaseFormatter()],
                    controller: _tarihCtrl,
                    readOnly: true,
                    onTap: _openMultiDateCalendarDialog,
                    decoration: InputDecoration(
                      labelText: 'Tarih (Maç Günlerini Seç)',
                      hintText: 'Takvimi açmak için dokunun',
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
                  const SizedBox(height: 10),
                  TextField(
                    inputFormatters: [TrUpperCaseFormatter()],
                    controller: _bashakemCtrl,
                    onChanged: (_) => _syncToModelWithoutRebuild(),
                    decoration: const InputDecoration(labelText: 'Başhakem'),
                  ),
                ] else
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
                          onChanged: (_) => _syncToModelWithoutRebuild(),
                          decoration: const InputDecoration(labelText: 'Başhakem'),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),
                TextField(
                  inputFormatters: [TrUpperCaseFormatter()],
                  controller: _yerCtrl,
                  onChanged: (_) => _syncToModelWithoutRebuild(),
                  decoration: const InputDecoration(labelText: 'Spor Salonu / Yer'),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (widget.allTournaments != null || widget.onOpenAllResults != null)
                      FilledButton.icon(
                        onPressed: widget.allTournaments != null
                            ? _openEditableResultsDialog
                            : widget.onOpenAllResults,
                        icon: const Icon(Icons.emoji_events_outlined),
                        label: const Text('Müsabaka Sonuç Listesi'),
                      ),
                    FilledButton.icon(
                      onPressed: _saveInfo,
                      icon: const Icon(Icons.save),
                      label: const Text('Bilgileri Kaydet'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Grup ve Eleme Yapısı (${t.category})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(t.structureText(), style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: isMobile ? double.infinity : 225,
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
                          width: isMobile ? double.infinity : 195,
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
                  value: t.sharedThirds,
                  title: const Text('3./4.lük Maçı Yerine İki Üçüncülük (3. / 3.) Belirle'),
                  subtitle: Text(
                    t.isLeague
                        ? (widget.mode.isTeamMode
                            ? 'Açıkken lig sıralamasındaki 3. ve 4. okul takımı ortak 3. kabul edilir.'
                            : 'Açıkken lig sıralamasındaki 3. ve 4. sporcu ortak 3. kabul edilir.')
                        : (widget.mode.isTeamMode
                            ? 'Açıkken yarı finalde elenen iki okul takımı da ortak 3. kabul edilir.'
                            : 'Açıkken yarı finalde elenen iki sporcu da ortak 3. kabul edilir.'),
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
            ),
          ),
        ),
        if (widget.mode.isTeamMode) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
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
                          ? 'Alt maç setleri 21 sayı üzerinden (2 sayı fark, maks. 30) değerlendirilir.'
                          : 'Alt maç setleri 15 sayı üzerinden (2 sayı fark, maks. 21) değerlendirilir.',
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
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yedekleme (Save) ve Sıfırlama',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tüm kategoriler, sporcu havuzları, maç skorları ve hakem bilgilerini tek bir yedek dosyasına kaydedebilir, geri yükleyebilir veya yeni turnuva için sıfırlayabilirsiniz.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (widget.onExportBackup != null)
                      FilledButton.icon(
                        onPressed: widget.onExportBackup,
                        icon: const Icon(Icons.save_alt),
                        label: const Text('Tüm Ayarları Kaydet (Save)'),
                      ),
                    if (widget.onImportBackup != null)
                      OutlinedButton.icon(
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
            ),
          ),
        ),
      ],
    );
  }
}
