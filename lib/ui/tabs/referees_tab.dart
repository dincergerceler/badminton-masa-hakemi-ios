import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../core/badminton_core.dart';
import '../../core/pdf_service.dart';
import '../../core/tr_upper_formatter.dart';
import '../../core/ios_export_helper.dart';

class RefereesTab extends StatefulWidget {
  final Tournament tournament;
  final VoidCallback onChanged;

  const RefereesTab({
    super.key,
    required this.tournament,
    required this.onChanged,
  });

  @override
  State<RefereesTab> createState() => _RefereesTabState();
}

class _RefereesTabState extends State<RefereesTab> {
  String _search = '';
  bool _onlySelected = false;

  String _csvEscape(String val, {bool forceText = false}) {
    final v = val.trim();
    if (forceText && v.isNotEmpty) {
      return '="' + v.replaceAll('"', '""') + '"';
    }
    if (v.contains(';') || v.contains('"') || v.contains('\n') || v.contains('\r')) {
      return '"' + v.replaceAll('"', '""') + '"';
    }
    return v;
  }

  String _cleanCell(String raw) {
    var s = raw.trim();
    if (s.startsWith('="') && s.endsWith('"') && s.length >= 3) {
      s = s.substring(2, s.length - 1);
    } else if (s.startsWith('"') && s.endsWith('"') && s.length >= 2) {
      s = s.substring(1, s.length - 1);
    }
    return s.replaceAll('""', '"').trim();
  }

  String _decodeTurkishBytes(List<int> bytes) {
    try {
      return utf8.decode(bytes, allowMalformed: false);
    } on FormatException {
      const cp1254Extra = <int, int>{
        0x80: 0x20AC,
        0x82: 0x201A,
        0x83: 0x0192,
        0x84: 0x201E,
        0x85: 0x2026,
        0x86: 0x2020,
        0x87: 0x2021,
        0x88: 0x02C6,
        0x89: 0x2030,
        0x8A: 0x0160,
        0x8B: 0x2039,
        0x8C: 0x0152,
        0x91: 0x2018,
        0x92: 0x2019,
        0x93: 0x201C,
        0x94: 0x201D,
        0x95: 0x2022,
        0x96: 0x2013,
        0x97: 0x2014,
        0x98: 0x02DC,
        0x99: 0x2122,
        0x9A: 0x0161,
        0x9B: 0x203A,
        0x9C: 0x0153,
        0x9F: 0x0178,
        0xD0: 0x011E,
        0xDD: 0x0130,
        0xDE: 0x015E,
        0xF0: 0x011F,
        0xFD: 0x0131,
        0xFE: 0x015F,
      };
      final sb = StringBuffer();
      for (final b in bytes) {
        sb.writeCharCode(cp1254Extra[b] ?? b);
      }
      return sb.toString();
    }
  }

  Future<void> _exportRefereesExcel() async {
    final allValid = widget.tournament.hakemler.where((h) => h.ad.trim().isNotEmpty).toList();
    if (allValid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Dışa aktarılacak kayıtlı hakem bulunamadı.")),
      );
      return;
    }

    try {
      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

      final buf = StringBuffer();
      buf.write('\uFEFF');
      buf.writeln("AD SOYAD;HAKEMLİK TÜRÜ;T.C. KİMLİK NO;IBAN;TELEFON;YOL ÜCRETİ;SEANS;GSB");

      for (final h in allValid) {
        final row = [
          _csvEscape(h.ad),
          _csvEscape(trUpper(h.tur)),
          _csvEscape(h.tc, forceText: true),
          _csvEscape(h.iban),
          _csvEscape(h.tel, forceText: true),
          _csvEscape(h.yol),
          _csvEscape(h.seans),
          _csvEscape(h.gsb ? 'EVET' : 'HAYIR'),
        ].join(';');
        buf.writeln(row);
      }

      if (!mounted) return;
      await CrossPlatformFileExporter.exportTextFile(
        context: context,
        dialogTitle: "Tüm Hakemleri Excel Dosyası Olarak Kaydet",
        fileName: 'Hakem_Listesi_$stamp.csv',
        extension: 'csv',
        content: buf.toString(),
        successPrefix: '${allValid.length} hakem aktarıldı',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Excel çıktısı oluşturulamadı: $e')),
        );
      }
    }
  }

  Map<String, int> _parseAndMergeReferees(String rawText) {
    final cleaned = rawText.replaceFirst('\uFEFF', '');
    final lines = const LineSplitter().convert(cleaned);
    int added = 0;
    int updated = 0;

    for (final line in lines) {
      if (line.trim().isEmpty) continue;
      final delimiter = line.contains('\t') ? '\t' : ';';
      final cols = line.split(delimiter).map(_cleanCell).toList();
      if (cols.isEmpty) continue;

      final ad = trUpper(cols[0]);
      if (ad.isEmpty || ad == 'AD SOYAD' || ad == 'ADI SOYADI' || ad == 'HAKEM ADI') {
        continue;
      }

      String colAt(int idx) => idx < cols.length ? cols[idx] : '';

      final rawTur = colAt(1);
      String matchedTur = '';
      if (rawTur.isNotEmpty) {
        final upTur = trUpper(rawTur);
        for (final t in kHakemTurleri) {
          if (t.isNotEmpty && trUpper(t) == upTur) {
            matchedTur = t;
            break;
          }
        }
        if (matchedTur.isEmpty) matchedTur = upTur;
      }

      final tc = colAt(2).replaceAll(RegExp(r'\s+'), '');
      final rawIban = colAt(3);
      final iban = rawIban.isEmpty ? '' : fmtIban(rawIban);
      final tel = colAt(4).trim();
      final yol = trUpper(colAt(5));
      final seans = colAt(6).trim();
      final gsbRaw = trUpper(colAt(7));
      final gsb = gsbRaw == 'EVET' || gsbRaw == '1' || gsbRaw == 'VAR' || gsbRaw == 'TRUE';

      int existingIdx = -1;
      for (int i = 0; i < widget.tournament.hakemler.length; i++) {
        final h = widget.tournament.hakemler[i];
        if ((tc.isNotEmpty && h.tc.trim() == tc) || trUpper(h.ad.trim()) == ad) {
          existingIdx = i;
          break;
        }
      }

      if (existingIdx >= 0) {
        final h = widget.tournament.hakemler[existingIdx];
        h.ad = ad;
        if (matchedTur.isNotEmpty) h.tur = matchedTur;
        if (tc.isNotEmpty) h.tc = tc;
        if (iban.isNotEmpty) h.iban = iban;
        if (tel.isNotEmpty) h.tel = tel;
        if (yol.isNotEmpty) h.yol = yol;
        if (seans.isNotEmpty) h.seans = seans;
        if (colAt(7).isNotEmpty) h.gsb = gsb;
        updated++;
      } else {
        widget.tournament.hakemler.add(
          RefereeEntry(
            ad: ad,
            tur: matchedTur,
            tc: tc,
            iban: iban,
            tel: tel,
            yol: yol,
            seans: seans,
            gsb: gsb,
            sec: false,
          ),
        );
        added++;
      }
    }

    return {'added': added, 'updated': updated};
  }

  Future<void> _importRefereesExcelDialog() async {
    final pasteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final dlgW = (MediaQuery.of(ctx).size.width - 32).clamp(280.0, 540.0);
        return AlertDialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          title: const Text("Excel'den Hakem Listesi Ekle"),
          content: SizedBox(
            width: dlgW,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "İki kolay yöntemden birini kullanabilirsiniz:\n"
                    '1) Daha önce dışa aktardığınız veya Excel\'de "CSV UTF-8" olarak kaydettiğiniz dosyayı seçin.\n'
                    "2) Excel/Notlar satırlarını kopyalayıp doğrudan aşağıdaki kutuya yapıştırın.",
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      "Sütun Sırası:\nAD SOYAD  |  HAKEMLİK TÜRÜ  |  T.C. KİMLİK NO  |  IBAN  |  TELEFON  |  YOL ÜCRETİ  |  SEANS  |  GSB",
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final res = await FilePicker.platform.pickFiles(
                          dialogTitle: "Excel / CSV Hakem Dosyası Seç",
                          type: FileType.any,
                          withData: true,
                        );
                        if (res == null || res.files.isEmpty) return;
                        try {
                          final picked = res.files.single;
                          final List<int> bytes;
                          if (picked.path != null && picked.path!.isNotEmpty) {
                            bytes = await File(picked.path!).readAsBytes();
                          } else if (picked.bytes != null) {
                            bytes = picked.bytes!;
                          } else {
                            return;
                          }
                          final text = _decodeTurkishBytes(bytes);
                          final result = _parseAndMergeReferees(text);
                          final added = result['added'] ?? 0;
                          final updated = result['updated'] ?? 0;
                          if (added > 0 || updated > 0) {
                            widget.onChanged();
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  "Aktarım tamamlandı: $added yeni hakem eklendi, $updated mevcut hakem güncellendi.",
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Dosya okunamadı: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.folder_open),
                      label: const Text("Cihazdan CSV / TXT Dosyası Seç"),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pasteCtrl,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: "Veya Kopyaladığınız Satırları Buraya Yapıştırın",
                      hintText: "DİNÇER GERÇELER;İl Hakemi;11111111111;TR...;05...;MUDANYA;2;EVET",
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Kapat")),
            FilledButton.icon(
              onPressed: () {
                if (pasteCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Lütfen önce satır yapıştırın veya yukarıdan dosya seçin.")),
                  );
                  return;
                }
                final result = _parseAndMergeReferees(pasteCtrl.text);
                final added = result['added'] ?? 0;
                final updated = result['updated'] ?? 0;
                if (added > 0 || updated > 0) {
                  widget.onChanged();
                }
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      "Aktarım tamamlandı: $added yeni hakem eklendi, $updated mevcut hakem güncellendi.",
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.playlist_add_check),
              label: const Text("Yapıştırılanları Ekle"),
            ),
          ],
        );
      },
    );

    pasteCtrl.dispose();
  }

  Future<void> _bulkAssignSeansDialog(List<RefereeEntry> selectedList) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Görevlilere Toplu Seans Ata (${selectedList.length} Hakem)'),
        content: SizedBox(
          width: (MediaQuery.of(ctx).size.width - 48).clamp(260.0, 360.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Seçili (görevli) tüm hakemlere aynı seans sayısını tek seferde atayabilirsiniz.",
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Seans Sayısı (Boş = Temizle)",
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("İptal")),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Uygula"),
          ),
        ],
      ),
    );
    if (ok == true) {
      final val = ctrl.text.trim();
      for (final h in selectedList) {
        h.seans = val;
      }
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              val.isEmpty
                  ? '${selectedList.length} görevli hakemin seans bilgisi temizlendi.'
                  : '${selectedList.length} görevli hakeme "$val" seans atandı.',
            ),
          ),
        );
      }
    }
    ctrl.dispose();
  }

  Future<void> _confirmResetAssignedReferees(int assignedCount) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.person_remove_alt_1_outlined, color: Colors.deepPurple, size: 38),
        title: const Text("Görevli Hakemleri Sıfırla"),
        content: Text(
          'Seçili (görevli) olarak işaretlenmiş $assignedCount hakemin görevli seçimi kaldırılacaktır.\n\n'
          "Kayıtlı hakem listesi silinmez; yalnızca görevli seçimleri sıfırlanır. Devam etmek istiyor musunuz?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Vazgeç"),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.deepPurple.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.person_remove_alt_1_outlined),
            label: const Text("Evet, Görevlileri Sıfırla"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      for (final h in widget.tournament.hakemler) {
        h.sec = false;
      }
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Tüm görevli hakem seçimleri sıfırlandı.")),
        );
      }
    }
  }

  Future<void> _confirmResetSessions(int count) async {
    final sessionsFilled =
        widget.tournament.hakemler.where((h) => h.seans.trim().isNotEmpty).length;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.restart_alt_rounded, color: Colors.orange, size: 38),
        title: const Text("Seansları Sıfırla"),
        content: Text(
          'Kayıtlı hakemlere girilmiş seans bilgileri ($sessionsFilled hakemde kayıtlı, toplam $count hakem) temizlenecektir.\n\n'
          "Hakem kayıtları silinmez; yalnızca seans değerleri sıfırlanır. Devam etmek istiyor musunuz?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Vazgeç"),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.orange.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.restart_alt_rounded),
            label: const Text("Evet, Seansları Sıfırla"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      for (final h in widget.tournament.hakemler) {
        h.seans = '';
      }
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Tüm hakemlerin seans bilgileri sıfırlandı.")),
        );
      }
    }
  }

  Future<void> _confirmResetReferees(int count) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 38),
        title: const Text("Hakem Bilgilerini Sıfırla"),
        content: Text(
          'Kayıtlı tüm hakem bilgileri ($count hakem) kalıcı olarak silinecektir.\n\n'
          "Bu işlem geri alınamaz. Silmek istediğinizden emin misiniz?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Vazgeç"),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.delete_sweep),
            label: const Text("Evet, Hakemleri Sıfırla"),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      widget.tournament.hakemler.clear();
      widget.onChanged();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Tüm hakem bilgileri sıfırlandı.")),
        );
      }
    }
  }

  Future<void> _editReferee({RefereeEntry? existing, int? index}) async {
    final adCtrl = TextEditingController(text: existing?.ad ?? '');
    final tcCtrl = TextEditingController(text: existing?.tc ?? '');
    final ibanCtrl = TextEditingController(text: existing?.iban ?? '');
    final telCtrl = TextEditingController(text: existing?.tel ?? '');
    final seansCtrl = TextEditingController(text: existing?.seans ?? '');
    final yolCtrl = TextEditingController(text: existing?.yol ?? '');
    String tur = trUpper(existing?.tur ?? '').trim();
    bool gsb = existing?.gsb ?? false;

    final baseTypes = kHakemTurleri
        .map((e) => trUpper(e).trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    if (tur.isNotEmpty && !baseTypes.contains(tur)) {
      baseTypes.add(tur);
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          title: Text(existing == null ? "Yeni Hakem Ekle" : "Hakem Düzenle"),
          content: SizedBox(
            width: (MediaQuery.of(ctx).size.width - 32).clamp(280.0, 440.0),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    inputFormatters: [TrUpperCaseFormatter()],
                    controller: adCtrl,
                    decoration: const InputDecoration(labelText: "Ad Soyad"),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String?>(
                    value: tur.isEmpty ? null : tur,
                    hint: const Text("Hakemlik Türü Seçiniz"),
                    decoration: const InputDecoration(labelText: "Hakemlik Türü"),
                    items: baseTypes
                        .map((e) => DropdownMenuItem<String?>(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (v) => setDlg(() => tur = (v ?? '').trim()),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    inputFormatters: [TrUpperCaseFormatter()],
                    controller: tcCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "T.C. Kimlik No"),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    inputFormatters: [TrUpperCaseFormatter()],
                    controller: ibanCtrl,
                    decoration: const InputDecoration(labelText: "IBAN (TR...)"),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          inputFormatters: [TrUpperCaseFormatter()],
                          controller: telCtrl,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(labelText: "Telefon"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          inputFormatters: [TrUpperCaseFormatter()],
                          controller: seansCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: "Seans Sayısı"),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    inputFormatters: [TrUpperCaseFormatter()],
                    controller: yolCtrl,
                    decoration: const InputDecoration(
                      labelText: "Yol Ücreti (Örn: MUDANYA, İNEGÖL)",
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: gsb,
                    onChanged: (v) => setDlg(() => gsb = v ?? false),
                    title: const Text("GSB Personeli"),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("İptal")),
            FilledButton(
              onPressed: () {
                if (!tcOk(tcCtrl.text)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("T.C. Kimlik numarası geçersiz!")),
                  );
                  return;
                }
                if (!ibanOk(ibanCtrl.text)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("IBAN formatı geçersiz (TR + 24 rakam olmalı)!")),
                  );
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text("Kaydet"),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      final entry = RefereeEntry(
        ad: trUpper(adCtrl.text.trim()),
        tur: trUpper(tur),
        tc: tcCtrl.text.trim(),
        iban: fmtIban(ibanCtrl.text),
        tel: telCtrl.text.trim(),
        seans: seansCtrl.text.trim(),
        yol: trUpper(yolCtrl.text.trim()),
        gsb: gsb,
        sec: existing?.sec ?? false,
      );
      if (index == null) {
        widget.tournament.hakemler.add(entry);
      } else {
        widget.tournament.hakemler[index] = entry;
      }
      widget.onChanged();
    }
    adCtrl.dispose();
    tcCtrl.dispose();
    ibanCtrl.dispose();
    telCtrl.dispose();
    seansCtrl.dispose();
    yolCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allValid = widget.tournament.hakemler.where((h) => h.ad.trim().isNotEmpty).toList();
    final selectedList = allValid.where((h) => h.sec).toList();
    final isMobile = MediaQuery.of(context).size.width < 680;

    final visible = allValid.where((h) {
      if (_onlySelected && !h.sec) return false;
      if (_search.isEmpty) return true;
      return trUpper(h.ad).contains(_search) ||
          trUpper(h.tur).contains(_search) ||
          h.tc.contains(_search) ||
          h.tel.contains(_search) ||
          trUpper(h.yol).contains(_search);
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editReferee(),
        icon: const Icon(Icons.person_add),
        label: const Text("Hakem Ekle"),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Kayıtlı: ${allValid.length}  •  Görevli: ${selectedList.length}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      onPressed: allValid.isEmpty ? null : _exportRefereesExcel,
                      icon: const Icon(Icons.table_view_outlined, size: 17),
                      label: const Text("Excel'e Aktar"),
                    ),
                    OutlinedButton.icon(
                      onPressed: _importRefereesExcelDialog,
                      icon: const Icon(Icons.upload_file_outlined, size: 17),
                      label: const Text("Excel'den Ekle"),
                    ),
                    OutlinedButton.icon(
                      onPressed: selectedList.isEmpty
                          ? null
                          : () => _bulkAssignSeansDialog(selectedList),
                      icon: const Icon(Icons.bolt, size: 17),
                      label: const Text("Toplu Seans"),
                    ),
                    FilledButton.icon(
                      onPressed: selectedList.isEmpty
                          ? null
                          : () => PdfService.previewReferees(context, widget.tournament, selectedList),
                      icon: const Icon(Icons.print_outlined, size: 17),
                      label: Text('Yazdır (${selectedList.length})'),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Sıfırlama Seçenekleri',
                      icon: const Icon(Icons.restart_alt_rounded),
                      onSelected: (v) {
                        if (v == 'reset_all' && allValid.isNotEmpty) {
                          _confirmResetReferees(allValid.length);
                        } else if (v == 'reset_sessions' &&
                            allValid.any((h) => h.seans.trim().isNotEmpty)) {
                          _confirmResetSessions(allValid.length);
                        } else if (v == 'reset_assigned' && selectedList.isNotEmpty) {
                          _confirmResetAssignedReferees(selectedList.length);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'reset_assigned',
                          enabled: selectedList.isNotEmpty,
                          child: const Text('Görevli Seçimlerini Sıfırla'),
                        ),
                        PopupMenuItem(
                          value: 'reset_sessions',
                          enabled: allValid.any((h) => h.seans.trim().isNotEmpty),
                          child: const Text('Seansları Sıfırla'),
                        ),
                        PopupMenuItem(
                          value: 'reset_all',
                          enabled: allValid.isNotEmpty,
                          child: const Text('Tüm Hakemleri Sıfırla'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (allValid.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    inputFormatters: [TrUpperCaseFormatter()],
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search, size: 18),
                      hintText: "Hakem adı, türü, T.C. veya telefon ara...",
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _search = trUpper(v.trim())),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilterChip(
                        label: Text('Sadece Görevliler (${selectedList.length})'),
                        selected: _onlySelected,
                        onSelected: (v) => setState(() => _onlySelected = v),
                      ),
                      TextButton(
                        onPressed: () {
                          for (final h in visible) {
                            h.sec = true;
                          }
                          widget.onChanged();
                        },
                        child: const Text("Tümünü Seç"),
                      ),
                      TextButton(
                        onPressed: selectedList.isEmpty
                            ? null
                            : () {
                                for (final h in allValid) {
                                  h.sec = false;
                                }
                                widget.onChanged();
                              },
                        child: const Text("Seçimi Temizle"),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          Expanded(
            child: visible.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        allValid.isEmpty
                            ? 'Henüz hakem eklenmedi. Sağ alttan tek tek veya üstten "Excel\'den Ekle" ile toplu ekleyebilirsiniz.'
                            : "Aramanıza veya filtrenize uyan hakem bulunamadı.",
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 84),
                    itemCount: visible.length,
                    onReorder: (oldIndex, newIndex) {
                      if (newIndex > oldIndex) newIndex -= 1;
                      if (oldIndex < 0 ||
                          oldIndex >= visible.length ||
                          newIndex < 0 ||
                          newIndex >= visible.length ||
                          oldIndex == newIndex) {
                        return;
                      }
                      final movedItem = visible[oldIndex];
                      final targetItem = visible[newIndex];
                      final allList = widget.tournament.hakemler;
                      final fromAllIdx = allList.indexOf(movedItem);
                      final toAllIdx = allList.indexOf(targetItem);
                      if (fromAllIdx < 0 || toAllIdx < 0 || fromAllIdx == toAllIdx) {
                        return;
                      }
                      final item = allList.removeAt(fromAllIdx);
                      allList.insert(toAllIdx, item);
                      widget.onChanged();
                    },
                    itemBuilder: (ctx, idx) {
                      final h = visible[idx];
                      final realIdx = widget.tournament.hakemler.indexOf(h);
                      return Card(
                        key: ValueKey('ref_${realIdx}_${h.tc}_${h.ad}'),
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: Theme.of(ctx).colorScheme.outlineVariant.withOpacity(0.55),
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  ReorderableDragStartListener(
                                    index: idx,
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 2),
                                      child: Icon(
                                        Icons.drag_indicator_rounded,
                                        color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  Checkbox(
                                    visualDensity: VisualDensity.compact,
                                    value: h.sec,
                                    onChanged: (v) {
                                      h.sec = v ?? false;
                                      widget.onChanged();
                                    },
                                  ),
                                  Expanded(
                                    child: InkWell(
                                      onTap: () {
                                        h.sec = !h.sec;
                                        widget.onChanged();
                                      },
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  h.ad,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                              if (h.sec)
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.teal.withOpacity(0.15),
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: const Text(
                                                    "Görevli",
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.teal,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            [
                                              if (h.tur.isNotEmpty) trUpper(h.tur),
                                              if (h.tc.isNotEmpty) 'TC: ${h.tc}',
                                              if (h.yol.isNotEmpty) 'Yol: ${h.yol}',
                                              if (!isMobile && h.iban.isNotEmpty) h.iban,
                                            ].join(' • '),
                                            style: Theme.of(ctx).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (!isMobile) ...[
                                    _InlineSeansField(
                                      value: h.seans,
                                      onChanged: (val) {
                                        h.seans = val;
                                        widget.onChanged();
                                      },
                                    ),
                                    IconButton(
                                      tooltip: "Düzenle",
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _editReferee(existing: h, index: realIdx),
                                    ),
                                    IconButton(
                                      tooltip: "Sil",
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () {
                                        widget.tournament.hakemler.removeAt(realIdx);
                                        widget.onChanged();
                                      },
                                    ),
                                  ],
                                ],
                              ),
                              if (isMobile) ...[
                                const Divider(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _InlineSeansField(
                                      value: h.seans,
                                      onChanged: (val) {
                                        h.seans = val;
                                        widget.onChanged();
                                      },
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: "Düzenle",
                                          icon: const Icon(Icons.edit_outlined, size: 20),
                                          onPressed: () => _editReferee(existing: h, index: realIdx),
                                        ),
                                        IconButton(
                                          tooltip: "Sil",
                                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                          onPressed: () {
                                            widget.tournament.hakemler.removeAt(realIdx);
                                            widget.onChanged();
                                          },
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _InlineSeansField extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _InlineSeansField({
    required this.value,
    required this.onChanged,
  });

  @override
  State<_InlineSeansField> createState() => _InlineSeansFieldState();
}

class _InlineSeansFieldState extends State<_InlineSeansField> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _InlineSeansField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _ctrl.text) {
      _ctrl.text = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _step(int delta) {
    final cur = int.tryParse(_ctrl.text.trim()) ?? 0;
    final next = cur + delta;
    final nextText = next <= 0 ? '' : '$next';
    _ctrl.text = nextText;
    widget.onChanged(nextText);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final capsuleRadius = BorderRadius.circular(999);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: "Seans Azalt",
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.remove_circle_outline, size: 21),
          onPressed: () => _step(-1),
        ),
        const SizedBox(width: 2),
        SizedBox(
          width: 62,
          child: TextField(
            controller: _ctrl,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: [TrUpperCaseFormatter()],
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              labelText: "Seans",
              hintText: "0",
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
              border: OutlineInputBorder(borderRadius: capsuleRadius),
              enabledBorder: OutlineInputBorder(
                borderRadius: capsuleRadius,
                borderSide: BorderSide(color: cs.outline),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: capsuleRadius,
                borderSide: BorderSide(color: cs.primary, width: 1.8),
              ),
            ),
            onChanged: (v) => widget.onChanged(v.trim()),
          ),
        ),
        const SizedBox(width: 2),
        IconButton(
          tooltip: "Seans Artır",
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.add_circle_outline, size: 21),
          onPressed: () => _step(1),
        ),
      ],
    );
  }
}
