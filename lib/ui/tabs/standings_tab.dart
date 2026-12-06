import 'package:flutter/material.dart';
import '../../core/badminton_core.dart';
import '../../core/pdf_service.dart';

class StandingsTab extends StatelessWidget {
  final Tournament tournament;

  const StandingsTab({super.key, required this.tournament});

  Widget _buildRealisticTrophy() {
    return SizedBox(
      width: 24,
      height: 26,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Sol kulp
          Positioned(
            left: 1,
            top: 4,
            child: Container(
              width: 6,
              height: 10,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFFB7791F), width: 1.8),
              ),
            ),
          ),
          // Sag kulp
          Positioned(
            right: 1,
            top: 4,
            child: Container(
              width: 6,
              height: 10,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: const Color(0xFFB7791F), width: 1.8),
              ),
            ),
          ),
          // Kaide / taban
          Positioned(
            bottom: 0,
            child: Container(
              width: 14,
              height: 4,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(1.5),
                gradient: const LinearGradient(
                  colors: [Color(0xFF5D3A00), Color(0xFF975A16), Color(0xFF5D3A00)],
                ),
              ),
            ),
          ),
          // Govde / sap
          Positioned(
            bottom: 3,
            child: Container(
              width: 5,
              height: 5,
              color: const Color(0xFFD69E2E),
            ),
          ),
          // Kupa haznesi
          Positioned(
            top: 2,
            child: Container(
              width: 14,
              height: 13,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(3),
                  bottom: Radius.circular(7),
                ),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFF3B0),
                    Color(0xFFFFC107),
                    Color(0xFFB7791F),
                  ],
                ),
                border: Border.all(color: const Color(0xFF744210), width: 1.1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.22),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRealisticMedal(int rankIndex, {required bool isSharedThird}) {
    final List<Color> gradientColors;
    final Color rimColor;
    final Color innerBg;
    final Color textColor;
    final String badgeText;

    if (rankIndex == 0) {
      // Gercekci Altin Madalya
      gradientColors = const [
        Color(0xFFFFF3B0),
        Color(0xFFFFC107),
        Color(0xFFD48806),
      ];
      rimColor = const Color(0xFF8C5A00);
      innerBg = const Color(0xFFFFCA28);
      textColor = const Color(0xFF5D3A00);
      badgeText = '1';
    } else if (rankIndex == 1) {
      // Gercekci Gumus Madalya
      gradientColors = const [
        Color(0xFFF4F7F9),
        Color(0xFFCFD8DC),
        Color(0xFF78909C),
      ];
      rimColor = const Color(0xFF455A64);
      innerBg = const Color(0xFFECEFF1);
      textColor = const Color(0xFF263238);
      badgeText = '2';
    } else if (rankIndex == 2 || isSharedThird) {
      // Gercekci Bronz Madalya (3. veya ortak 3.luk acikken 4. sporcu)
      gradientColors = const [
        Color(0xFFF6C699),
        Color(0xFFCD7F32),
        Color(0xFF7E4312),
      ];
      rimColor = const Color(0xFF542B09);
      innerBg = const Color(0xFFD98A3C);
      textColor = const Color(0xFF3E1E04);
      badgeText = '3';
    } else {
      // Tik kapaliyken 4. sporcunun madalyasinda 4 yazar
      gradientColors = const [
        Color(0xFFECEFF1),
        Color(0xFFB0BEC5),
        Color(0xFF607D8B),
      ];
      rimColor = const Color(0xFF37474F);
      innerBg = const Color(0xFFCFD8DC);
      textColor = const Color(0xFF263238);
      badgeText = '4';
    }

    return SizedBox(
      width: 24,
      height: 30,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Ust kurdele / baglanti halkasi
          Positioned(
            top: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: 0.28,
                  child: Container(
                    width: 6,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.red.shade700,
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
                ),
                Transform.rotate(
                  angle: -0.28,
                  child: Container(
                    width: 6,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade800,
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Madalya dis diski (metalik gradyan + dis cerceve)
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
              border: Border.all(color: rimColor, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.28),
                  blurRadius: 2.5,
                  offset: const Offset(0, 1.5),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: innerBg,
                  border: Border.all(color: rimColor.withOpacity(0.55), width: 0.8),
                ),
                alignment: Alignment.center,
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankingCard(Tournament t, List<String?> ranking) {
    return Card(
      color: Colors.amber.withOpacity(0.14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _buildRealisticTrophy(),
                const SizedBox(width: 8),
                Text(
                  t.isLeague ? 'Lig Usulü Derece' : 'Turnuva Dereceleri',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < 4; i++)
              if (ranking[i] != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      _buildRealisticMedal(i, isSharedThird: t.sharedThirds && i == 3),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${(t.sharedThirds && (i == 2 || i == 3)) ? '3.' : '${i + 1}.'} ${ranking[i]} — ${t.nameOf(ranking[i])}${t.clubOf(ranking[i]).isNotEmpty ? ' (${t.clubOf(ranking[i])})' : ''}',
                          style: TextStyle(
                            fontWeight: i == 0 ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = tournament;
    final ranking = t.finalRanking();
    final hasRanking = ranking.any((e) => e != null);
    final koMatches = t.fixture.where((m) => m.stage != 'G').toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              t.isLeague ? 'Lig Usulü Puan Durumu' : 'Grup Puan Durumları',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!t.isLeague && koMatches.isNotEmpty)
                  FilledButton.icon(
                    onPressed: () => PdfService.previewKnockoutBracket(context, t),
                    icon: const Icon(Icons.account_tree_outlined),
                    label: const Text('Eleme Çizelgesi'),
                  ),
                FilledButton.tonalIcon(
                  onPressed: () => PdfService.previewStandings(context, t),
                  icon: const Icon(Icons.print),
                  label: const Text('Önizle / Yazdır'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Lig Usulunde derece karti ustte gorunur
        if (t.isLeague && hasRanking) _buildRankingCard(t, ranking),
        for (final g in t.groups) _buildGroupCard(context, t, g),
        if (!t.isLeague && koMatches.isNotEmpty) ...[
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('ELEMELER', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              IconButton.filledTonal(
                tooltip: 'Eleme Çizelgesini Önizle / Yazdır',
                onPressed: () => PdfService.previewKnockoutBracket(context, t),
                icon: const Icon(Icons.print_outlined),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final m in koMatches)
            Card(
              child: ListTile(
                leading: Chip(label: Text(kStageNames[m.stage] ?? m.stage)),
                title: Text('${t.displaySide(m.a)}  vs  ${t.displaySide(m.b)}'),
                subtitle: Text('Maç #${m.no} • ${t.resultOf(m.no)?.scoreText() ?? 'Bekliyor'}'),
              ),
            ),
        ],
        // Gruplu + Eleme turnuvada derece karti elemelerden sonra en altta gorunur
        if (!t.isLeague && hasRanking) ...[
          const SizedBox(height: 12),
          _buildRankingCard(t, ranking),
        ],
      ],
    );
  }

  Widget _buildGroupCard(BuildContext context, Tournament t, String g) {
    final res = t.groupTable(g);
    final topLimit = t.isLeague ? 4 : 2;
    final isTeam = t.category.toUpperCase().contains('TAKIM');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  t.isLeague ? 'LİG USULÜ SIRALAMA' : '$g GRUBU',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Chip(
                  label: Text(res.done ? 'Tamamlandı' : 'Devam Ediyor'),
                  backgroundColor: res.done ? Colors.teal.withOpacity(0.15) : null,
                ),
              ],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 18,
                columns: [
                  const DataColumn(label: Text('#')),
                  const DataColumn(label: Text('Kura')),
                  DataColumn(label: Text(isTeam ? 'Takım' : 'Sporcu')),
                  const DataColumn(label: Text('O')),
                  const DataColumn(label: Text('G')),
                  const DataColumn(label: Text('M')),
                  const DataColumn(label: Text('Set Av.')),
                  const DataColumn(label: Text('Sayı Av.')),
                  const DataColumn(label: Text('Puan')),
                ],
                rows: res.rows.asMap().entries.map((e) {
                  final rank = e.key + 1;
                  final r = e.value;
                  final qualifies = rank <= topLimit;
                  return DataRow(
                    color: qualifies ? WidgetStatePropertyAll(Colors.teal.withOpacity(0.08)) : null,
                    cells: [
                      DataCell(Text('$rank', style: TextStyle(fontWeight: qualifies ? FontWeight.bold : FontWeight.normal))),
                      DataCell(Text(r.kura)),
                      DataCell(Text(r.ad)),
                      DataCell(Text('${r.o}')),
                      DataCell(Text('${r.g}')),
                      DataCell(Text('${r.m}')),
                      DataCell(Text('${r.av}')),
                      DataCell(Text('${r.pa}')),
                      DataCell(Text('${r.puan}', style: const TextStyle(fontWeight: FontWeight.bold))),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
