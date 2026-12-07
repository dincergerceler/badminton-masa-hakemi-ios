import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'badminton_core.dart';
import 'embedded_logos.dart';
import 'team_match_model.dart';
import 'group_16_support.dart';
import 'knockout_club_separator.dart';

class PdfPreviewPage extends StatelessWidget {
  final String title;
  final String fileName;
  final PdfPageFormat initialPageFormat;
  final Future<Uint8List> Function(PdfPageFormat format) buildPdf;

  const PdfPreviewPage({
    super.key,
    required this.title,
    required this.fileName,
    required this.initialPageFormat,
    required this.buildPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: PdfPreview(
        build: buildPdf,
        pdfFileName: fileName,
        initialPageFormat: initialPageFormat,
        allowPrinting: true,
        allowSharing: true,
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        loadingWidget: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Baskı önizleme hazırlanıyor...'),
            ],
          ),
        ),
      ),
    );
  }
}

class PdfService {
  static Future<pw.Font> _fontRegular() => PdfGoogleFonts.notoSansRegular();
  static Future<pw.Font> _fontBold() => PdfGoogleFonts.notoSansBold();

  static Future<pw.MemoryImage?> _loadLogo() async {
    try {
      final data = await rootBundle.load('assets/images/tbf_logo.png');
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static Future<pw.MemoryImage?> _loadGsbLogo() async {
    try {
      final data = await rootBundle.load('assets/images/gsb_logo.png');
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  /// Tek bir mac (veya matchNo == 0 ise Bos Mac Kagidi) icin uygulama ici Baski Onizleme acar.
  static Future<void> previewMatchSheet(BuildContext context, Tournament t, int matchNo) async {
    await previewMatchSheets(context, t, [matchNo]);
  }

  /// Birden fazla mac kagidi icin uygulama ici Baski Onizleme acar.
  static Future<void> previewMatchSheets(BuildContext context, Tournament t, List<int> matchNos) async {
    if (matchNos.isEmpty) return;
    final title = matchNos.length == 1
        ? (matchNos.first == 0 ? 'Baskı Önizleme — Boş Maç Kağıdı' : 'Baskı Önizleme — Maç #${matchNos.first}')
        : 'Baskı Önizleme — ${matchNos.length} Maç Kağıdı';
    final fileName = matchNos.length == 1
        ? (matchNos.first == 0
            ? 'Bos_Mac_Kagidi_${catSlug(t.category)}.pdf'
            : 'Mac_${matchNos.first}_${catSlug(t.category)}.pdf')
        : 'Mac_Kagitlari_${catSlug(t.category)}.pdf';

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          title: title,
          fileName: fileName,
          initialPageFormat: PdfPageFormat.a4.landscape,
          buildPdf: (_) => _buildMatchSheetsBytes(t, matchNos),
        ),
      ),
    );
  }

  static Future<Uint8List> _buildMatchSheetsBytes(Tournament t, List<int> matchNos) async {
    final regular = await _fontRegular();
    final bold = await _fontBold();
    final logo = await _loadLogo();

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    for (final no in matchNos) {
      doc.addPage(_buildMatchSheetPage(t, no, logo));
    }
    return doc.save();
  }

  static pw.Page _buildMatchSheetPage(Tournament t, int no, pw.MemoryImage? logo) {
    final blank = no == 0;
    final m = blank ? null : t.fixture.cast<MatchDef?>().firstWhere((item) => item?.no == no, orElse: () => null);
    final rec = blank ? MatchRecord() : t.matchRecord(no);
    final res = blank ? null : t.resultOf(no);

    String matchTitle = '';
    if (!blank && m != null) {
      final noStr = no.toString().padLeft(2, '0');
      if (m.stage == 'G') {
        matchTitle = t.isLeague
            ? '$noStr. Maç - Lig Usulü (${m.a.label()}-${m.b.label()})'
            : '$noStr. Maç (${m.a.label()}-${m.b.label()})';
      } else {
        final stName = kStageNames[m.stage] ?? m.stage;
        matchTitle = '$noStr. Maç - $stName (${m.a.label()} - ${m.b.label()})';
      }
    }

    List<String> linesA;
    List<String> linesB;
    String clubA = '';
    String clubB = '';
    if (blank || m == null) {
      linesA = t.isDoubles ? ['', ''] : [''];
      linesB = t.isDoubles ? ['', ''] : [''];
    } else {
      final ka = t.resolve(m.a);
      final kb = t.resolve(m.b);
      final nameA = ka != null ? t.nameOf(ka) : m.a.label();
      final nameB = kb != null ? t.nameOf(kb) : m.b.label();
      clubA = ka != null ? t.clubOf(ka).trim() : '';
      clubB = kb != null ? t.clubOf(kb).trim() : '';
      linesA = t.isDoubles ? splitPair(nameA) : [nameA];
      linesB = t.isDoubles ? splitPair(nameB) : [nameB];
    }

    final sets = (res != null && !res.bye) ? res.sets : <List<int>>[];

    String sc(int setIdx, int side) {
      if (setIdx >= sets.length) return '';
      return '${sets[setIdx][side]}';
    }

    pw.Widget infoRow(String label, String value, {int maxLines = 1, bool underline = true}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3.0),
        child: pw.Row(
          crossAxisAlignment: maxLines > 1 ? pw.CrossAxisAlignment.start : pw.CrossAxisAlignment.end,
          children: [
            pw.SizedBox(
              width: 54,
              child: pw.Text(label, style: const pw.TextStyle(fontSize: 7.5)),
            ),
            pw.Text(': ', style: const pw.TextStyle(fontSize: 7.5)),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.SizedBox(
                    height: maxLines > 1 ? null : 10,
                    child: pw.Align(
                      alignment: pw.Alignment.bottomLeft,
                      child: pw.Text(
                        value,
                        maxLines: maxLines,
                        style: pw.TextStyle(fontSize: maxLines > 1 ? 7.2 : 7.5, fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ),
                  if (underline) pw.Container(height: 0.6, color: PdfColors.grey700),
                ],
              ),
            ),
          ],
        ),
      );
    }

    pw.Widget playerBox(List<String> lines, int side, String clubName) {
      final topName = lines.isNotEmpty ? lines[0] : '';
      final bottomName = (t.isDoubles && lines.length > 1) ? lines[1] : '';

      final smallCornerBox = pw.Container(
        width: 16,
        height: 16,
        decoration: pw.BoxDecoration(
          border: pw.Border(
            top: const pw.BorderSide(color: PdfColors.black, width: 1.2),
            bottom: const pw.BorderSide(color: PdfColors.black, width: 1.2),
            left: side == 0 ? const pw.BorderSide(color: PdfColors.black, width: 1.2) : pw.BorderSide.none,
            right: side == 1 ? const pw.BorderSide(color: PdfColors.black, width: 1.2) : pw.BorderSide.none,
          ),
        ),
      );

      final nameColumn = pw.Expanded(
        flex: 4,
        child: pw.Column(
          children: [
            pw.Expanded(
              child: pw.Container(
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1.2)),
                ),
                child: pw.Text(
                  topName,
                  textAlign: pw.TextAlign.center,
                  maxLines: 2,
                  style: pw.TextStyle(
                    fontSize: t.isDoubles ? 8.5 : 9.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ),
            pw.Expanded(
              child: pw.Container(
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                child: pw.Text(
                  bottomName,
                  textAlign: pw.TextAlign.center,
                  maxLines: 2,
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      );

      final scoreColumn = pw.Container(
        width: 34,
        decoration: pw.BoxDecoration(
          border: side == 0
              ? const pw.Border(left: pw.BorderSide(color: PdfColors.black, width: 1.2))
              : const pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 1.2)),
        ),
        child: pw.Column(
          children: [
            for (int i = 0; i < 3; i++)
              pw.Expanded(
                child: pw.Container(
                  alignment: pw.Alignment.center,
                  decoration: i < 2
                      ? const pw.BoxDecoration(
                          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1)),
                        )
                      : null,
                  child: pw.Text(
                    sc(i, side),
                    style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      );

      final mainBox = pw.Expanded(
        child: pw.Container(
          height: 70,
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.black, width: 1.2),
          ),
          child: pw.Row(
            children: side == 0
                ? [nameColumn, scoreColumn]
                : [scoreColumn, nameColumn],
          ),
        ),
      );

      return pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Padding(
              padding: side == 0
                  ? const pw.EdgeInsets.only(left: 16, right: 34)
                  : const pw.EdgeInsets.only(left: 34, right: 16),
              child: pw.Container(
                height: 12,
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                child: pw.Text(
                  clubName,
                  maxLines: 1,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
                ),
              ),
            ),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: side == 0
                  ? [smallCornerBox, mainBox]
                  : [mainBox, smallCornerBox],
            ),
          ],
        ),
      );
    }

    pw.Widget scoreGrid() {
      pw.TableRow buildRow(String name, {bool thickTop = false}) {
        return pw.TableRow(
          decoration: thickTop
              ? const pw.BoxDecoration(
                  border: pw.Border(top: pw.BorderSide(color: PdfColors.black, width: 1.4)),
                )
              : null,
          children: [
            pw.Container(
              height: 17.0,
              alignment: pw.Alignment.centerLeft,
              padding: const pw.EdgeInsets.symmetric(horizontal: 3),
              child: pw.Text(name, maxLines: 1, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
            ),
            pw.Container(height: 17.0),
            for (int c = 0; c < 30; c++) pw.Container(height: 17.0),
          ],
        );
      }

      final colWidths = <int, pw.TableColumnWidth>{
        0: const pw.FlexColumnWidth(5.5),
        1: const pw.FlexColumnWidth(1.1),
        for (int c = 0; c < 30; c++) c + 2: const pw.FlexColumnWidth(0.85),
      };

      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Table(
          columnWidths: colWidths,
          border: pw.TableBorder.all(color: PdfColors.black, width: 0.6),
          children: [
            buildRow(linesA.isNotEmpty ? linesA[0] : ''),
            buildRow(linesA.length > 1 ? linesA[1] : ''),
            buildRow(linesB.isNotEmpty ? linesB[0] : '', thickTop: true),
            buildRow(linesB.length > 1 ? linesB[1] : ''),
          ],
        ),
      );
    }

    return pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(20),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.SizedBox(
            height: 46,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.SizedBox(
                  width: 215,
                  child: pw.Align(
                    alignment: pw.Alignment.bottomLeft,
                    child: pw.Text(
                      matchTitle,
                      style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ),
                pw.Expanded(
                  child: pw.Center(
                    child: pw.Text(
                      (t.info['kapsam'] ?? '').trim().isNotEmpty
                          ? t.info['kapsam']!.trim()
                          : 'TÜRKİYE BADMİNTON FEDERASYONU',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ),
                pw.SizedBox(
                  width: 215,
                  child: logo != null
                      ? pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Image(logo, height: 42, fit: pw.BoxFit.contain),
                        )
                      : pw.SizedBox(),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 205,
                child: pw.Column(
                  children: [
                    infoRow('Turnuva', t.info['ad'] ?? '', maxLines: 3, underline: false),
                    infoRow('Müsabaka', blank ? '' : t.category),
                    infoRow('Saha No', rec.kort),
                    infoRow('Tarih', t.info['tarih'] ?? ''),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Row(
                  children: [
                    playerBox(linesA, 0, clubA),
                    pw.SizedBox(width: 10),
                    playerBox(linesB, 1, clubB),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.SizedBox(
                width: 205,
                child: pw.Column(
                  children: [
                    infoRow('Saha Hakemi', rec.hakem),
                    infoRow('Servis Hakemi', ''),
                    infoRow('Başlama Saati', rec.baslangic),
                    infoRow('Bitiş Saati', rec.bitis),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          for (int g = 0; g < 5; g++) scoreGrid(),
          pw.Spacer(),
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 180, right: 24),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Başhakem', style: const pw.TextStyle(fontSize: 9.5)),
                pw.Column(
                  children: [
                    pw.Text(t.info['bashakem'] ?? '', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Turnuva Başhakemi', style: const pw.TextStyle(fontSize: 9)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Tum grup puan durumlarini uygulama ici Baski Onizleme ile acar.
  static Future<void> previewStandings(BuildContext context, Tournament t) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          title: 'Baskı Önizleme — ${t.category} Puan Durumu',
          fileName: 'PuanDurumu_${catSlug(t.category)}.pdf',
          initialPageFormat: PdfPageFormat.a4,
          buildPdf: (_) => _buildStandingsBytes(t),
        ),
      ),
    );
  }

  static Future<Uint8List> _buildStandingsBytes(Tournament t) async {
    final regular = await _fontRegular();
    final bold = await _fontBold();
    final logo = await _loadLogo();
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final isTeam = t.category.toUpperCase().contains('TAKIM');
    final koMatches = t.isLeague ? <MatchDef>[] : t.fixture.where((m) => m.stage != 'G').toList();
    final ranking = t.finalRanking();
    final hasRanking = ranking.any((e) => e != null);

    String rankLabelFor(int i) {
      if (t.sharedThirds && (i == 2 || i == 3)) {
        return '3. DERECE';
      }
      return '${i + 1}. DERECE';
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      t.info['kapsam'] ?? 'TÜRKİYE BADMİNTON FEDERASYONU',
                      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900),
                    ),
                    pw.Text(
                      t.info['ad'] ?? 'TURNUVA',
                      style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      '${t.category} PUAN DURUMU',
                      style: pw.TextStyle(fontSize: 12.5, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ),
              if (logo != null) pw.Image(logo, height: 36, fit: pw.BoxFit.contain),
            ],
          ),
          pw.SizedBox(height: 12),
          for (final g in t.groups) ...[
            pw.Text(
              t.isLeague ? 'LİG USULÜ SIRALAMA' : '$g GRUBU',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800),
            ),
            pw.SizedBox(height: 4),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.black, width: 0.9),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _cell('#', bold: true, center: true),
                    _cell('Kura', bold: true, center: true),
                    _cell(isTeam ? 'Takım' : 'Sporcu', bold: true),
                    _cell('O', bold: true, center: true),
                    _cell('G', bold: true, center: true),
                    _cell('M', bold: true, center: true),
                    _cell('Set Av.', bold: true, center: true),
                    _cell('Sayı Av.', bold: true, center: true),
                    _cell('Puan', bold: true, center: true),
                  ],
                ),
                ...t.groupTable(g).rows.asMap().entries.map((e) {
                  final idx = e.key + 1;
                  final r = e.value;
                  return pw.TableRow(children: [
                    _cell('$idx', center: true),
                    _cell(r.kura, center: true),
                    _cell(r.ad),
                    _cell('${r.o}', center: true),
                    _cell('${r.g}', center: true),
                    _cell('${r.m}', center: true),
                    _cell('${r.av}', center: true),
                    _cell('${r.pa}', center: true),
                    _cell('${r.puan}', bold: true, center: true),
                  ]);
                }),
              ],
            ),
            pw.SizedBox(height: 12),
          ],
          if (koMatches.isNotEmpty) ...[
            pw.SizedBox(height: 6),
            pw.Text(
              'ELEMELER',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800),
            ),
            pw.SizedBox(height: 4),
            pw.Table(
              columnWidths: const {
                0: pw.FixedColumnWidth(36),
                1: pw.FlexColumnWidth(1.4),
                2: pw.FlexColumnWidth(3.2),
                3: pw.FlexColumnWidth(1.8),
              },
              border: pw.TableBorder.all(color: PdfColors.black, width: 0.9),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _cell('Maç', bold: true, center: true),
                    _cell('Tur', bold: true),
                    _cell('Karşılaşma', bold: true),
                    _cell('Sonuç', bold: true, center: true),
                  ],
                ),
                for (final m in koMatches)
                  pw.TableRow(children: [
                    _cell('#${m.no}', center: true),
                    _cell(kStageNames[m.stage] ?? m.stage),
                    _cell('${t.displaySide(m.a)}  vs  ${t.displaySide(m.b)}', bold: true),
                    _cell(t.resultOf(m.no)?.scoreText() ?? 'Bekliyor', center: true),
                  ]),
              ],
            ),
            pw.SizedBox(height: 14),
          ],
          if (hasRanking) ...[
            pw.SizedBox(height: 6),
            pw.Text(
              'SONUÇ / DERECELER',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.teal800),
            ),
            pw.SizedBox(height: 4),
            pw.Table(
              columnWidths: const {
                0: pw.FlexColumnWidth(1.3),
                1: pw.FixedColumnWidth(46),
                2: pw.FlexColumnWidth(2.6),
                3: pw.FlexColumnWidth(2.2),
              },
              border: pw.TableBorder.all(color: PdfColors.black, width: 0.9),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _cell('Derece', bold: true),
                    _cell('Kura', bold: true, center: true),
                    _cell(isTeam ? 'Takım' : 'Sporcu', bold: true),
                    _cell('Kulüp', bold: true),
                  ],
                ),
                for (int i = 0; i < 4; i++)
                  if (ranking[i] != null)
                    pw.TableRow(children: [
                      _cell(rankLabelFor(i), bold: true),
                      _cell(ranking[i]!, center: true),
                      _cell(t.nameOf(ranking[i]), bold: i == 0),
                      _cell(t.clubOf(ranking[i])),
                    ]),
              ],
            ),
            pw.SizedBox(height: 12),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static List<String> resultCategoryOrderFor(Map<String, Tournament> allTournaments) {
    final isSchool = allTournaments.keys.any((k) => k == 'ERKEK TAKIMI' || k == 'KIZ TAKIMI') &&
        !allTournaments.keys.any((k) => k == 'TEK ERKEKLER');
    if (isSchool) {
      return const <String>[
        'ERKEK TAKIMI',
        'KIZ TAKIMI',
      ];
    }
    return const <String>[
      'TEK KIZLAR',
      'TEK ERKEKLER',
      'ÇİFT KIZLAR',
      'ÇİFT ERKEKLER',
      'KARIŞIK ÇİFTLER',
    ];
  }

  static Future<void> previewAllResults(
    BuildContext context,
    Map<String, Tournament> allTournaments, {
    Map<String, List<List<String>>>? manualOverrides,
    Map<String, String>? headerOverride,
  }) async {
    final ordered = resultCategoryOrderFor(allTournaments);
    final first = allTournaments[ordered.first] ?? allTournaments.values.first;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          title: 'Baskı Önizleme — Müsabaka Sonuç Listesi',
          fileName: 'Musabaka_Sonuc_Listesi.pdf',
          initialPageFormat: PdfPageFormat.a4,
          buildPdf: (_) => _buildAllResultsBytes(
            allTournaments,
            first,
            manualOverrides: manualOverrides,
            headerOverride: headerOverride,
          ),
        ),
      ),
    );
  }

  static String _displayCategoryLabel(String internalCategory) {
    switch (internalCategory.trim().toUpperCase()) {
      case 'TEK KIZLAR':
        return 'TEK KADINLAR';
      case 'ÇİFT KIZLAR':
        return 'ÇİFT KADINLAR';
      case 'KARIŞIK ÇİFTLER':
        return 'KARIŞIK ÇİFTLER';
      default:
        return internalCategory.trim().toUpperCase();
    }
  }

  static String buildOfficialIntroSentence(Map<String, String> info) {
    final tarih = (info['tarih'] ?? '').trim();
    final yer = (info['yer'] ?? '').trim();
    final ad = (info['ad'] ?? '').trim();

    final yerMetni = yer.isNotEmpty ? '$yer ' : '';
    final turnuvaMetni = ad.isNotEmpty
        ? '$ad müsabakalarında'
        : 'Badminton müsabakalarında';

    if (tarih.isNotEmpty && yer.isNotEmpty) {
      return '$tarih tarihinde ${yerMetni}yapılan $turnuvaMetni dereceye giren sporcular aşağıda belirtilmiştir.';
    }
    if (tarih.isNotEmpty) {
      return '$tarih tarihinde yapılan $turnuvaMetni dereceye giren sporcular aşağıda belirtilmiştir.';
    }
    if (yer.isNotEmpty) {
      return '${yerMetni}yapılan $turnuvaMetni dereceye giren sporcular aşağıda belirtilmiştir.';
    }
    return 'Yapılan $turnuvaMetni dereceye giren sporcular aşağıda belirtilmiştir.';
  }

  static List<List<String>> autoRowsForCategory(Tournament t) {
    final ranking = t.finalRanking();
    final bool useSharedThird = t.sharedThirds;
    final out = <List<String>>[];

    for (int i = 0; i < 4; i++) {
      final kura = ranking[i];
      if (kura == null) continue;
      final siraNo = (useSharedThird && (i == 2 || i == 3)) ? '3' : '${i + 1}';
      final ad = t.nameOf(kura).trim();
      final kulup = t.clubOf(kura).trim();
      final sporcuAd = kulup.isNotEmpty ? '$ad ($kulup)' : ad;
      out.add([siraNo, sporcuAd]);
    }

    if (out.isEmpty) {
      final emptyRanks = useSharedThird ? ['1', '2', '3', '3'] : ['1', '2', '3', '4'];
      for (final rNo in emptyRanks) {
        out.add([rNo, '']);
      }
    }
    return out;
  }

  static Future<Uint8List> _buildAllResultsBytes(
    Map<String, Tournament> allTournaments,
    Tournament sample, {
    Map<String, List<List<String>>>? manualOverrides,
    Map<String, String>? headerOverride,
  }) async {
    final regular = await _fontRegular();
    final bold = await _fontBold();
    final logo = await _loadLogo();
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final info = sample.info;
    const defaultKurum = 'BURSA GENÇLİK VE SPOR İL MÜDÜRLÜĞÜNE';
    final defaultIntro = buildOfficialIntroSentence(info);
    final defaultBashakem = (info['bashakem'] ?? '').trim();

    final kurumBasligi = (headerOverride?['kapsam'] ?? '').trim().isNotEmpty
        ? headerOverride!['kapsam']!.trim()
        : defaultKurum;
    final introSentence = (headerOverride?['giris'] ?? '').trim().isNotEmpty
        ? headerOverride!['giris']!.trim()
        : defaultIntro;
    final bashakem = (headerOverride?['bashakem'] ?? '').trim().isNotEmpty
        ? headerOverride!['bashakem']!.trim()
        : defaultBashakem;

    final orderedKeys = resultCategoryOrderFor(allTournaments);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 26, 32, 26),
        build: (ctx) => [
          pw.Center(
            child: pw.Text(
              kurumBasligi,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 12.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logo != null) ...[
                pw.Image(logo, height: 38, fit: pw.BoxFit.contain),
                pw.SizedBox(width: 12),
              ],
              pw.Expanded(
                child: pw.Text(
                  introSentence,
                  style: const pw.TextStyle(fontSize: 9.5),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          for (final catKey in orderedKeys) ...[
            _buildOfficialCategoryTable(
              _displayCategoryLabel(catKey),
              allTournaments[catKey] ?? Tournament(category: catKey),
              customRows: manualOverrides?[catKey],
            ),
            pw.SizedBox(height: 10),
          ],
          pw.SizedBox(height: 18),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.SizedBox(
                width: 220,
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      bashakem.isNotEmpty ? bashakem : 'BAŞHAKEM',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Turnuva Başhakemi',
                      textAlign: pw.TextAlign.center,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildOfficialCategoryTable(
    String categoryLabel,
    Tournament t, {
    List<List<String>>? customRows,
  }) {
    final sourceRows = customRows ?? autoRowsForCategory(t);
    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
        children: [
          _officialCell('SIRA NO', bold: true, center: true),
          _officialCell(
            categoryLabel.contains('TAKIM') ? 'OKUL / TAKIM ADI' : 'SPORCULAR',
            bold: true,
          ),
          _officialCell('KATEGORİ', bold: true, center: true),
        ],
      ),
    ];

    for (int i = 0; i < sourceRows.length; i++) {
      final pair = sourceRows[i];
      final siraNo = pair.isNotEmpty ? pair[0] : '${i + 1}';
      final sporcuAd = pair.length > 1 ? pair[1] : '';
      rows.add(
        pw.TableRow(
          children: [
            _officialCell(siraNo, bold: true, center: true),
            _officialCell(sporcuAd, bold: siraNo == '1'),
            _officialCell(categoryLabel, center: true),
          ],
        ),
      );
    }

    return pw.Table(
      columnWidths: const {
        0: pw.FixedColumnWidth(62),
        1: pw.FlexColumnWidth(1.0),
        2: pw.FixedColumnWidth(125),
      },
      border: pw.TableBorder.all(color: PdfColors.black, width: 0.9),
      children: rows,
    );
  }

  static pw.Widget _officialCell(String text, {bool bold = false, bool center = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _cell(String text, {bool bold = false, bool center = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 9.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  /// Secili (gorevli) hakemlerin bilgilerini tum musabaka bilgileri (tarih dahil) ile
  /// ve tum hakemleri tek sayfaya sigdiracak sekilde A4 yatay PDF olarak acar.
  static Future<void> previewReferees(
    BuildContext context,
    Tournament t,
    List<RefereeEntry> selected,
  ) async {
    if (selected.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          title: 'Baskı Önizleme — Görevli Hakem Listesi (${selected.length})',
          fileName: 'Gorevli_Hakemler_${catSlug(t.category)}.pdf',
          initialPageFormat: PdfPageFormat.a4.landscape,
          buildPdf: (_) => _buildRefereesBytes(t, selected),
        ),
      ),
    );
  }

  static Future<Uint8List> _buildRefereesBytes(
    Tournament t,
    List<RefereeEntry> selected,
  ) async {
    final regular = await _fontRegular();
    final bold = await _fontBold();
    final logo = await _loadLogo();

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final count = selected.length;
    const double pageMarginV = 11.0;
    const double pageMarginH = 16.0;

    final kapsamRaw = (t.info['kapsam'] ?? '').trim();
    final kapsam = kapsamRaw.isNotEmpty ? kapsamRaw : 'TÜRKİYE BADMİNTON FEDERASYONU';
    final turnuvaAdi = (t.info['ad'] ?? '').trim();
    final tarih = (t.info['tarih'] ?? '').trim();
    final yer = (t.info['yer'] ?? '').trim();
    final bashakem = (t.info['bashakem'] ?? '').trim();

    final kunyeSatir1 = <String>[
      if (turnuvaAdi.isNotEmpty) 'Turnuva Adı: $turnuvaAdi',
      if (tarih.isNotEmpty) 'Tarih: $tarih',
      if (yer.isNotEmpty) 'Spor Salonu / Yer: $yer',
    ].join('   •   ');

    final int extraInfoLines = kunyeSatir1.isNotEmpty ? 2 : 0;

    final double usablePageH = PdfPageFormat.a4.landscape.height - (pageMarginV * 2);
    final double headerBlockH = 38.0 + (extraInfoLines * 10.5);
    const double footerBlockH = 22.0;
    const double gapsH = 10.0;
    final double targetTableH =
        (usablePageH - headerBlockH - footerBlockH - gapsH).clamp(210.0, 505.0);
    final int totalRows = count + 1;
    final double rowHeight = (targetTableH / totalRows).clamp(11.0, 24.0);
    final double cellFontSize = (rowHeight * 0.54).clamp(6.1, 9.2);
    final double cellPadH = count >= 26 ? 3.5 : 5.0;

    final colWidths = <int, pw.TableColumnWidth>{
      0: const pw.FixedColumnWidth(24),  // #
      1: const pw.FlexColumnWidth(2.15), // Ad Soyad
      2: const pw.FlexColumnWidth(1.25), // Tur
      3: const pw.FlexColumnWidth(1.35), // TC
      4: const pw.FlexColumnWidth(2.60), // IBAN
      5: const pw.FlexColumnWidth(1.30), // Telefon
      6: const pw.FlexColumnWidth(1.15), // Yol Ucreti
      7: const pw.FixedColumnWidth(40),  // Seans
      8: const pw.FixedColumnWidth(42),  // GSB (HAYIR tam sigsin)
    };

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.symmetric(horizontal: pageMarginH, vertical: pageMarginV),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        kapsam,
                        style: pw.TextStyle(
                          fontSize: 10.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.teal900,
                        ),
                      ),
                      pw.SizedBox(height: 1.0),
                      pw.Text(
                        'GÖREVLİ HAKEM LİSTESİ ($count HAKEM)',
                        style: pw.TextStyle(
                          fontSize: 12.0,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (kunyeSatir1.isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 1.5),
                          child: pw.Text(
                            kunyeSatir1,
                            maxLines: 2,
                            style: pw.TextStyle(
                              fontSize: 7.8,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.grey900,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 10),
                if (logo != null)
                  pw.Image(
                    logo,
                    height: 32,
                    fit: pw.BoxFit.contain,
                  ),
              ],
            ),
            pw.SizedBox(height: 5),
            pw.Expanded(
              child: pw.Table(
                columnWidths: colWidths,
                border: pw.TableBorder.all(color: PdfColors.black, width: 0.85),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _refCell('#', bold: true, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                      _refCell('AD SOYAD', bold: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                      _refCell('HAKEMLİK TÜRÜ', bold: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                      _refCell('T.C. KİMLİK NO', bold: true, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                      _refCell('IBAN', bold: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                      _refCell('TELEFON', bold: true, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                      _refCell('YOL ÜCRETİ', bold: true, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                      _refCell('SEANS', bold: true, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: 2.0),
                      _refCell('GSB', bold: true, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: 2.0),
                    ],
                  ),
                  ...selected.asMap().entries.map((e) {
                    final idx = e.key + 1;
                    final h = e.value;
                    return pw.TableRow(
                      decoration: idx.isEven
                          ? const pw.BoxDecoration(color: PdfColors.grey100)
                          : null,
                      children: [
                        _refCell('$idx', center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                        _refCell(h.ad, bold: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                        _refCell(trUpper(h.tur), fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                        _refCell(h.tc, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                        _refCell(h.iban, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                        _refCell(h.tel, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                        _refCell(h.yol, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: cellPadH),
                        _refCell(h.seans, center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: 2.0),
                        _refCell(h.gsb ? 'EVET' : 'HAYIR', center: true, fontSize: cellFontSize, rowHeight: rowHeight, padH: 2.0),
                      ],
                    );
                  }),
                ],
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(right: 24),
                child: pw.Column(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    if (bashakem.isNotEmpty)
                      pw.Text(
                        bashakem,
                        style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                      ),
                    pw.SizedBox(height: 1.5),
                    pw.Text('Turnuva Başhakemi', style: const pw.TextStyle(fontSize: 8.0)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static pw.Widget _refCell(
    String text, {
    bool bold = false,
    bool center = false,
    double fontSize = 8.0,
    double rowHeight = 15.0,
    double padH = 4.5,
  }) {
    return pw.Container(
      height: rowHeight,
      alignment: center ? pw.Alignment.center : pw.Alignment.centerLeft,
      padding: pw.EdgeInsets.symmetric(horizontal: padH),
      child: pw.Text(
        text,
        maxLines: 1,
        textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static Future<void> previewKnockoutBracket(BuildContext context, Tournament t) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          title: 'Baskı Önizleme — ${t.category} Eleme Çizelgesi',
          fileName: 'Eleme_Cizelgesi_${catSlug(t.category)}.pdf',
          initialPageFormat: PdfPageFormat.a4.landscape,
          buildPdf: (_) => _buildKnockoutBracketBytes(t),
        ),
      ),
    );
  }

  static Future<Uint8List> _buildKnockoutBracketBytes(Tournament t) async {
    final regular = await _fontRegular();
    final bold = await _fontBold();
    final logo = await _loadLogo();
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final koMatches = t.fixture.where((m) => m.stage != 'G').toList();
    final r32 = koMatches.where((m) => m.stage == 'R32').toList();
    final r16 = koMatches.where((m) => m.stage == 'R16').toList();
    final qf = koMatches.where((m) => m.stage == 'QF').toList();
    final sf = koMatches.where((m) => m.stage == 'SF').toList();
    final fin = koMatches.where((m) => m.stage == 'F').toList();
    final b34 = koMatches.where((m) => m.stage == 'B34').toList();

    final stages = <({String title, List<MatchDef> matches})>[
      if (r32.isNotEmpty) (title: 'SON 32', matches: r32),
      if (r16.isNotEmpty) (title: 'SON 16', matches: r16),
      if (qf.isNotEmpty) (title: 'ÇEYREK FİNAL', matches: qf),
      if (sf.isNotEmpty) (title: 'YARI FİNAL', matches: sf),
      if (fin.isNotEmpty) (title: 'FİNAL', matches: fin),
    ];

    final ranking = t.finalRanking();
    final bool compact = r32.isNotEmpty || r16.isNotEmpty;
    final double fontSize = r32.isNotEmpty ? 5.8 : (r16.isNotEmpty ? 6.8 : 8.0);
    final double scoreBoxW = r32.isNotEmpty ? 12.0 : (r16.isNotEmpty ? 14.0 : 18.0);
    final double rowH = r32.isNotEmpty ? 11.5 : (r16.isNotEmpty ? 16.5 : 24.0);

    String sideLabel(MatchSlotRef ref) {
      final resolved = t.resolve(ref);
      if (resolved == null) return ref.label();
      if (resolved.startsWith('W#') || resolved.startsWith('L#')) {
        return resolved.substring(2);
      }
      final nm = t.nameOf(resolved).trim();
      if (nm.isEmpty || nm == resolved) return resolved;
      return '$resolved - $nm';
    }

    String setScore(MatchDef m, int setIdx, int side) {
      final res = t.resultOf(m.no);
      if (res == null || res.bye || setIdx >= res.sets.length) return '';
      return '${res.sets[setIdx][side]}';
    }

    pw.Widget slotRow(String text, List<String> scores, {bool topBorder = true}) {
      return pw.Container(
        height: rowH,
        decoration: pw.BoxDecoration(
          border: pw.Border(
            top: topBorder ? const pw.BorderSide(color: PdfColors.black, width: 0.8) : pw.BorderSide.none,
            bottom: const pw.BorderSide(color: PdfColors.black, width: 0.8),
            left: const pw.BorderSide(color: PdfColors.black, width: 0.8),
            right: const pw.BorderSide(color: PdfColors.black, width: 0.8),
          ),
        ),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.symmetric(horizontal: 3),
                child: pw.Align(
                  alignment: pw.Alignment.centerLeft,
                  child: pw.Text(
                    text,
                    maxLines: 1,
                    style: pw.TextStyle(fontSize: fontSize, fontWeight: pw.FontWeight.bold),
                  ),
                ),
              ),
            ),
            for (int i = 0; i < 3; i++)
              pw.Container(
                width: scoreBoxW,
                height: rowH,
                alignment: pw.Alignment.center,
                decoration: const pw.BoxDecoration(
                  border: pw.Border(left: pw.BorderSide(color: PdfColors.black, width: 0.7)),
                ),
                child: pw.Text(
                  i < scores.length ? scores[i] : '',
                  style: pw.TextStyle(fontSize: fontSize, fontWeight: pw.FontWeight.bold),
                ),
              ),
          ],
        ),
      );
    }

    pw.Widget matchBox(MatchDef m, {bool showMatchNo = false}) {
      final sA = [setScore(m, 0, 0), setScore(m, 1, 0), setScore(m, 2, 0)];
      final sB = [setScore(m, 0, 1), setScore(m, 1, 1), setScore(m, 2, 1)];
      return pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (showMatchNo)
            pw.Container(
              width: r32.isNotEmpty ? 20 : 26,
              height: rowH * 2,
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 0.8),
              ),
              child: pw.Text(
                '${m.no}',
                style: pw.TextStyle(fontSize: fontSize, fontWeight: pw.FontWeight.bold),
              ),
            ),
          pw.Expanded(
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                slotRow(sideLabel(m.a), sA, topBorder: true),
                slotRow(sideLabel(m.b), sB, topBorder: false),
              ],
            ),
          ),
        ],
      );
    }

    pw.TableRow metaRow(String label, String value) {
      return pw.TableRow(
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
            child: pw.Text(label, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2.5),
            child: pw.Text(':', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
            child: pw.Text(value, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
          ),
        ],
      );
    }

    String rankName(int i) {
      final k = i < ranking.length ? ranking[i] : null;
      if (k == null) return '';
      final nm = t.nameOf(k).trim();
      final cl = t.clubOf(k).trim();
      return cl.isNotEmpty ? '$nm ($cl)' : nm;
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.fromLTRB(18, 14, 18, 14),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Text(
                t.info['kapsam']?.trim().isNotEmpty == true
                    ? t.info['kapsam']!.trim()
                    : 'TÜRKİYE BADMİNTON FEDERASYONU',
                style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Container(
                  width: 145,
                  height: 52,
                  padding: const pw.EdgeInsets.all(4),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.black, width: 0.8),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: logo != null
                      ? pw.Image(logo, fit: pw.BoxFit.contain)
                      : pw.Center(
                          child: pw.Text(
                            'TÜRKİYE BADMİNTON\nFEDERASYONU',
                            textAlign: pw.TextAlign.center,
                            style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                ),
                pw.SizedBox(width: 14),
                pw.Expanded(
                  child: pw.Table(
                    border: pw.TableBorder.all(color: PdfColors.black, width: 0.8),
                    columnWidths: const {
                      0: pw.FixedColumnWidth(115),
                      1: pw.FixedColumnWidth(14),
                      2: pw.FlexColumnWidth(1),
                    },
                    children: [
                      metaRow('MÜSABAKA ADI', t.info['ad'] ?? ''),
                      metaRow('YERİ', t.info['yer'] ?? ''),
                      metaRow('TARİHİ', t.info['tarih'] ?? ''),
                      metaRow('KATEGORİ', t.category),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            if (stages.isEmpty)
              pw.Expanded(
                child: pw.Center(
                  child: pw.Text(
                    'Bu kategoride eleme turu bulunmamaktadır (Lig Usulü).',
                    style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                  ),
                ),
              )
            else ...[
              pw.Row(
                children: [
                  for (int sIdx = 0; sIdx < stages.length; sIdx++) ...[
                    if (sIdx > 0) pw.SizedBox(width: compact ? 4 : 8),
                    pw.Expanded(
                      flex: sIdx == 0 ? 11 : 10,
                      child: pw.Row(
                        children: [
                          if (sIdx == 0)
                            pw.SizedBox(
                              width: r32.isNotEmpty ? 20 : 26,
                              child: pw.Text(
                                'MAÇ\nNU.',
                                textAlign: pw.TextAlign.center,
                                style: pw.TextStyle(fontSize: 6.5, fontWeight: pw.FontWeight.bold),
                              ),
                            ),
                          pw.Expanded(
                            child: pw.Text(
                              stages[sIdx].title,
                              textAlign: pw.TextAlign.center,
                              style: pw.TextStyle(fontSize: compact ? 7.5 : 8.5, fontWeight: pw.FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Expanded(
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: [
                    for (int sIdx = 0; sIdx < stages.length; sIdx++) ...[
                      if (sIdx > 0) pw.SizedBox(width: compact ? 4 : 8),
                      pw.Expanded(
                        flex: sIdx == 0 ? 11 : 10,
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                          children: [
                            for (final m in stages[sIdx].matches)
                              matchBox(m, showMatchNo: sIdx == 0),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            pw.SizedBox(height: 8),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.SizedBox(
                  width: 240,
                  child: b34.isNotEmpty
                      ? pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          mainAxisSize: pw.MainAxisSize.min,
                          children: [
                            pw.Text(
                              "3.'lük - 4.'lük MAÇI",
                              style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                            ),
                            pw.SizedBox(height: 3),
                            matchBox(b34.first, showMatchNo: true),
                          ],
                        )
                      : pw.SizedBox(),
                ),
                pw.Spacer(),
                pw.SizedBox(
                  width: 270,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      pw.Center(
                        child: pw.Text(
                          'SONUÇ SIRALAMASI',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Table(
                        border: pw.TableBorder.all(color: PdfColors.black, width: 0.8),
                        columnWidths: const {
                          0: pw.FixedColumnWidth(28),
                          1: pw.FlexColumnWidth(1),
                        },
                        children: [
                          for (int i = 0; i < 4; i++)
                            pw.TableRow(
                              children: [
                                pw.Padding(
                                  padding: const pw.EdgeInsets.symmetric(vertical: 3),
                                  child: pw.Center(
                                    child: pw.Text(
                                      (t.sharedThirds && (i == 2 || i == 3))
                                          ? '3.'
                                          : '${i + 1}.',
                                      style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                                    ),
                                  ),
                                ),
                                pw.Padding(
                                  padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                                  child: pw.Text(
                                    rankName(i),
                                    style: pw.TextStyle(
                                      fontSize: 8,
                                      fontWeight: i == 0 ? pw.FontWeight.bold : pw.FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      pw.SizedBox(height: 10),
                      pw.Center(
                        child: pw.Column(
                          children: [
                            pw.Text(
                              (t.info['bashakem'] ?? '').trim().isNotEmpty
                                  ? t.info['bashakem']!.trim()
                                  : '....................................',
                              style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                            ),
                            pw.Text(
                              'Turnuva Başhakemi',
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return doc.save();
  }

  static Future<void> previewSchoolTeamFixtureSheet(
    BuildContext context,
    Tournament t,
    TeamMatchSheet sheet,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          title: 'Takım Maç Fikstürü — Maç #${sheet.matchNo.toString().padLeft(2, '0')}',
          fileName: 'Takim_Mac_Fiksturu_${sheet.matchNo.toString().padLeft(2, '0')}.pdf',
          initialPageFormat: PdfPageFormat.a4,
          buildPdf: (_) => _buildSchoolTeamSheetBytes(t, sheet),
        ),
      ),
    );
  }

  static Future<Uint8List> _buildSchoolTeamSheetBytes(
    Tournament t,
    TeamMatchSheet sheet,
  ) async {
    final regular = await _fontRegular();
    final bold = await _fontBold();
    final logo = await _loadLogo();
    final schoolLogo = pw.MemoryImage(kOkulSporlariLogoBytes);
    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    final ad = (t.info['ad'] ?? 'OKUL SPORLARI TAKIM MÜSABAKALARI').trim();
    final yerTarih = [
      if ((t.info['yer'] ?? '').trim().isNotEmpty) t.info['yer']!.trim(),
      if ((t.info['tarih'] ?? '').trim().isNotEmpty) t.info['tarih']!.trim(),
    ].join(' / ');
    final groupTitle = sheet.groupLabel.isNotEmpty ? '${sheet.groupLabel} GRUBU' : t.category;
    final matchLabel = '${sheet.matchNo}. Maç';

    pw.Page buildTeamPage({
      required String ownTeam,
      required String oppTeam,
      required List<String> roster,
      required bool isSideA,
    }) {
      const boxFill = PdfColors.grey100;
      const boxBorder = PdfColors.grey800;

      final rows = <pw.TableRow>[
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _teamHdrCell('SR.NU.', center: true),
            _teamHdrCell('SPORCUNUN ADI SOYADI'),
            _teamHdrCell('1.TEK', center: true),
            _teamHdrCell('2.TEK', center: true),
            _teamHdrCell('3.TEK', center: true),
            _teamHdrCell('1.ÇİFT', center: true),
            _teamHdrCell('2.ÇİFT', center: true),
          ],
        ),
      ];

      bool isAssigned(String playerName, String slotName) {
        final pUp = trUpper(playerName.trim());
        if (pUp.isEmpty) return false;
        final sm = sheet.subMatches.cast<TeamSubMatchEntry?>().firstWhere(
              (e) => e?.slot == slotName,
              orElse: () => null,
            );
        if (sm == null) return false;
        final list = isSideA ? sm.playersA : sm.playersB;
        return list.any((x) => trUpper(x.trim()) == pUp);
      }

      for (int r = 0; r < 10; r++) {
        final name = r < roster.length ? roster[r].trim() : '';
        rows.add(
          pw.TableRow(
            children: [
              _teamBodyCell('${r + 1}', center: true),
              _teamBodyCell(name, bold: name.isNotEmpty),
              for (final sl in kTeamSubMatchSlots)
                _teamBodyCell(isAssigned(name, sl) ? 'X' : '', bold: true, center: true),
            ],
          ),
        );
      }

      return pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(22, 16, 22, 16),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (logo != null)
                  pw.Image(logo, width: 138, height: 138, fit: pw.BoxFit.contain)
                else
                  pw.SizedBox(width: 138, height: 138),
                pw.SizedBox(width: 10),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        'TÜRKİYE BADMİNTON FEDERASYONU',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        ad,
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        '$groupTitle TAKIM LİSTESİ',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 10),
                pw.SizedBox(
                  width: 138,
                  height: 138,
                  child: pw.Center(
                    child: pw.Image(schoolLogo, width: 108, height: 108, fit: pw.BoxFit.contain),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: boxFill,
                border: pw.Border.all(color: boxBorder, width: 1.2),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                children: [
                  pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          'MÜSABAKA YERİ ve TARİHİ: $yerTarih',
                          style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 5),
                  pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          'TAKIM: $ownTeam',
                          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Text(
                          'RAKİP TAKIM: $oppTeam',
                          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 4),
                  pw.Row(
                    children: [
                      pw.Expanded(
                        child: pw.Text(
                          'LİSTE VERDİĞİ MAÇ: $matchLabel',
                          style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Expanded(
              child: pw.Table(
                columnWidths: const {
                  0: pw.FixedColumnWidth(46),
                  1: pw.FlexColumnWidth(3.4),
                  2: pw.FixedColumnWidth(48),
                  3: pw.FixedColumnWidth(48),
                  4: pw.FixedColumnWidth(48),
                  5: pw.FixedColumnWidth(48),
                  6: pw.FixedColumnWidth(48),
                },
                border: pw.TableBorder.all(color: PdfColors.black, width: 0.9),
                children: rows,
              ),
            ),
            pw.SizedBox(height: 22),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('İMZA: ______________________', style: const pw.TextStyle(fontSize: 9, color: PdfColors.black)),
                    pw.SizedBox(height: 5),
                    pw.Text('ADI SOYADI: ________________', style: const pw.TextStyle(fontSize: 9, color: PdfColors.black)),
                    pw.SizedBox(height: 5),
                    pw.Text('GÖREVİ: İdareci / Antrenör', style: const pw.TextStyle(fontSize: 9, color: PdfColors.black)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      (t.info['bashakem'] ?? '').trim(),
                      style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: PdfColors.black),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text('Turnuva Başhakemi', style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.black)),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
    }

    doc.addPage(
      buildTeamPage(
        ownTeam: sheet.teamA,
        oppTeam: sheet.teamB,
        roster: sheet.rosterA,
        isSideA: true,
      ),
    );
    doc.addPage(
      buildTeamPage(
        ownTeam: sheet.teamB,
        oppTeam: sheet.teamA,
        roster: sheet.rosterB,
        isSideA: false,
      ),
    );

    return doc.save();
  }

  static pw.Widget _teamHdrCell(String text, {bool center = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
      child: pw.Text(
        text,
        textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
        style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _teamBodyCell(String text, {bool bold = false, bool center = false}) {
    return pw.Container(
      alignment: center ? pw.Alignment.center : pw.Alignment.centerLeft,
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: pw.Text(
        text,
        textAlign: center ? pw.TextAlign.center : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static Future<void> previewSchoolFiveMatchSheets(
    BuildContext context,
    Tournament t,
    TeamMatchSheet sheet,
  ) async {
    final regular = await _fontRegular();
    final bold = await _fontBold();
    final logo = await _loadLogo();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          title: '5 Maç Hazır Maç Kağıdı — Maç #${sheet.matchNo.toString().padLeft(2, '0')}',
          fileName: 'Takim_5_Mac_Kagidi_${sheet.matchNo.toString().padLeft(2, '0')}.pdf',
          initialPageFormat: PdfPageFormat.a4.landscape,
          buildPdf: (_) async {
            final doc = pw.Document(
              theme: pw.ThemeData.withFont(base: regular, bold: bold),
            );
            for (int idx = 0; idx < sheet.subMatches.length; idx++) {
              final sm = sheet.subMatches[idx];
              final linesA = sm.playersA.isNotEmpty
                  ? sm.playersA
                  : (sm.isDoubles ? const ['', ''] : const ['']);
              final linesB = sm.playersB.isNotEmpty
                  ? sm.playersB
                  : (sm.isDoubles ? const ['', ''] : const ['']);

              final customT = Tournament(
                category: sm.isDoubles ? 'ÇİFT TAKIM MAÇI' : 'TEK TAKIM MAÇI',
                nGroups: t.nGroups,
                groupSize: t.groupSize,
                info: {
                  ...t.info,
                  'ad': (t.info['ad'] ?? 'OKUL SPORLARI').trim(),
                },
              );
              doc.addPage(_buildSchoolSubMatchSheetPage(
                baseTournament: t,
                customTournament: customT,
                matchNo: sheet.matchNo,
                subSlotLabel: '${sm.slot} MAÇI',
                teamA: sheet.teamA,
                teamB: sheet.teamB,
                linesA: linesA,
                linesB: linesB,
                isDoubles: sm.isDoubles,
                logo: logo,
              ));
            }
            return doc.save();
          },
        ),
      ),
    );
  }

  static pw.Page _buildSchoolSubMatchSheetPage({
    required Tournament baseTournament,
    required Tournament customTournament,
    required int matchNo,
    required String subSlotLabel,
    required String teamA,
    required String teamB,
    required List<String> linesA,
    required List<String> linesB,
    required bool isDoubles,
    required pw.MemoryImage? logo,
  }) {
    final topA1 = linesA.isNotEmpty ? linesA[0] : '';
    final topA2 = (isDoubles && linesA.length > 1) ? linesA[1] : '';
    final topB1 = linesB.isNotEmpty ? linesB[0] : '';
    final topB2 = (isDoubles && linesB.length > 1) ? linesB[1] : '';

    pw.Widget infoRow(String label, String value, {int maxLines = 1, bool underline = true}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3.0),
        child: pw.Row(
          crossAxisAlignment: maxLines > 1 ? pw.CrossAxisAlignment.start : pw.CrossAxisAlignment.end,
          children: [
            pw.SizedBox(
              width: 54,
              child: pw.Text(label, style: const pw.TextStyle(fontSize: 7.5)),
            ),
            pw.Text(': ', style: const pw.TextStyle(fontSize: 7.5)),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.SizedBox(
                    height: maxLines > 1 ? null : 10,
                    child: pw.Align(
                      alignment: pw.Alignment.bottomLeft,
                      child: pw.Text(
                        value,
                        maxLines: maxLines,
                        style: pw.TextStyle(fontSize: maxLines > 1 ? 7.2 : 7.5, fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ),
                  if (underline) pw.Container(height: 0.6, color: PdfColors.grey700),
                ],
              ),
            ),
          ],
        ),
      );
    }

    pw.Widget playerBox(String p1, String p2, int side, String schoolName) {
      final smallCornerBox = pw.Container(
        width: 16,
        height: 16,
        decoration: pw.BoxDecoration(
          border: pw.Border(
            top: const pw.BorderSide(color: PdfColors.black, width: 1.2),
            bottom: const pw.BorderSide(color: PdfColors.black, width: 1.2),
            left: side == 0 ? const pw.BorderSide(color: PdfColors.black, width: 1.2) : pw.BorderSide.none,
            right: side == 1 ? const pw.BorderSide(color: PdfColors.black, width: 1.2) : pw.BorderSide.none,
          ),
        ),
      );

      final nameColumn = pw.Expanded(
        flex: 4,
        child: pw.Column(
          children: [
            pw.Expanded(
              child: pw.Container(
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1.2)),
                ),
                child: pw.Text(
                  p1,
                  textAlign: pw.TextAlign.center,
                  maxLines: 2,
                  style: pw.TextStyle(fontSize: isDoubles ? 8.5 : 9.5, fontWeight: pw.FontWeight.bold),
                ),
              ),
            ),
            pw.Expanded(
              child: pw.Container(
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                child: pw.Text(
                  p2,
                  textAlign: pw.TextAlign.center,
                  maxLines: 2,
                  style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      );

      final scoreColumn = pw.Container(
        width: 34,
        decoration: pw.BoxDecoration(
          border: side == 0
              ? const pw.Border(left: pw.BorderSide(color: PdfColors.black, width: 1.2))
              : const pw.Border(right: pw.BorderSide(color: PdfColors.black, width: 1.2)),
        ),
        child: pw.Column(
          children: [
            for (int i = 0; i < 3; i++)
              pw.Expanded(
                child: pw.Container(
                  alignment: pw.Alignment.center,
                  decoration: i < 2
                      ? const pw.BoxDecoration(
                          border: pw.Border(bottom: pw.BorderSide(color: PdfColors.black, width: 1)),
                        )
                      : null,
                ),
              ),
          ],
        ),
      );

      final mainBox = pw.Expanded(
        child: pw.Container(
          height: 70,
          decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.black, width: 1.2)),
          child: pw.Row(
            children: side == 0 ? [nameColumn, scoreColumn] : [scoreColumn, nameColumn],
          ),
        ),
      );

      return pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Padding(
              padding: side == 0
                  ? const pw.EdgeInsets.only(left: 16, right: 34)
                  : const pw.EdgeInsets.only(left: 34, right: 16),
              child: pw.Container(
                height: 12,
                alignment: pw.Alignment.center,
                padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                child: pw.Text(
                  schoolName,
                  maxLines: 1,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
                ),
              ),
            ),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: side == 0 ? [smallCornerBox, mainBox] : [mainBox, smallCornerBox],
            ),
          ],
        ),
      );
    }

    pw.Widget scoreGrid() {
      pw.TableRow buildRow(String name, {bool thickTop = false}) {
        return pw.TableRow(
          decoration: thickTop
              ? const pw.BoxDecoration(
                  border: pw.Border(top: pw.BorderSide(color: PdfColors.black, width: 1.4)),
                )
              : null,
          children: [
            pw.Container(
              height: 17.0,
              alignment: pw.Alignment.centerLeft,
              padding: const pw.EdgeInsets.symmetric(horizontal: 3),
              child: pw.Text(name, maxLines: 1, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
            ),
            pw.Container(height: 17.0),
            for (int c = 0; c < 30; c++) pw.Container(height: 17.0),
          ],
        );
      }

      final colWidths = <int, pw.TableColumnWidth>{
        0: const pw.FlexColumnWidth(5.5),
        1: const pw.FlexColumnWidth(1.1),
        for (int c = 0; c < 30; c++) c + 2: const pw.FlexColumnWidth(0.85),
      };

      return pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Table(
          columnWidths: colWidths,
          border: pw.TableBorder.all(color: PdfColors.black, width: 0.6),
          children: [
            buildRow(topA1),
            buildRow(topA2),
            buildRow(topB1, thickTop: true),
            buildRow(topB2),
          ],
        ),
      );
    }

    return pw.Page(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(20),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.SizedBox(
            height: 46,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.SizedBox(
                  width: 215,
                  child: pw.Align(
                    alignment: pw.Alignment.bottomLeft,
                    child: pw.Text(
                      '$matchNo. Maç  -  $subSlotLabel',
                      style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ),
                pw.Expanded(
                  child: pw.Center(
                    child: pw.Text(
                      (baseTournament.info['kapsam'] ?? '').trim().isNotEmpty
                          ? baseTournament.info['kapsam']!.trim()
                          : 'TÜRKİYE BADMİNTON FEDERASYONU',
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ),
                pw.SizedBox(
                  width: 215,
                  child: logo != null
                      ? pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Image(logo, height: 42, fit: pw.BoxFit.contain),
                        )
                      : pw.SizedBox(),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 205,
                child: pw.Column(
                  children: [
                    infoRow('Turnuva', customTournament.info['ad'] ?? '', maxLines: 3, underline: false),
                    infoRow('Müsabaka', baseTournament.category),
                    infoRow('Saha No', ''),
                    infoRow('Tarih', baseTournament.info['tarih'] ?? ''),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Row(
                  children: [
                    playerBox(topA1, topA2, 0, teamA),
                    pw.SizedBox(width: 10),
                    playerBox(topB1, topB2, 1, teamB),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.SizedBox(
                width: 205,
                child: pw.Column(
                  children: [
                    infoRow('Saha Hakemi', ''),
                    infoRow('Servis Hakemi', ''),
                    infoRow('Başlama Saati', ''),
                    infoRow('Bitiş Saati', ''),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          for (int g = 0; g < 5; g++) scoreGrid(),
          pw.Spacer(),
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 180, right: 24),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Başhakem', style: const pw.TextStyle(fontSize: 9.5)),
                pw.Column(
                  children: [
                    pw.Text(baseTournament.info['bashakem'] ?? '', style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                    pw.Text('Turnuva Başhakemi', style: const pw.TextStyle(fontSize: 9)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
