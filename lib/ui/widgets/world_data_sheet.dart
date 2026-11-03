import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/match_controller.dart';

class WorldDataSheet extends StatefulWidget {
  const WorldDataSheet({
    super.key,
    required this.controller,
  });

  final MatchController controller;

  @override
  State<WorldDataSheet> createState() => _WorldDataSheetState();
}

class _WorldDataSheetState extends State<WorldDataSheet> {
  int _tabIndex = 0; // 0 = SIR Graph, 1 = Country Leaderboard
  String _sortField = 'infected'; // 'infected', 'dead', 'pop', 'name'
  bool _sortAscending = false;

  @override
  Widget build(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    return Material(
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space8),
              child: Row(
                children: [
                  const Icon(Icons.public, color: AppColors.primary, size: 20),
                  const SizedBox(width: AppSizes.space8),
                  Text(
                    isArabic ? 'بيانات العالم ونموذج المحاكاة (SIR)' : (isTurkish ? 'DÜNYA VERİLERİ VE SIR MODELİ' : 'WORLD DATA & SIR SIMULATION'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text),
                  ),
                  const Spacer(),
                  // Tabs: Graph vs Leaderboard
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment<int>(
                        value: 0,
                        icon: const Icon(Icons.show_chart, size: 16),
                        label: Text(isArabic ? 'الرسم البياني' : (isTurkish ? 'Grafik' : 'SIR Graph')),
                      ),
                      ButtonSegment<int>(
                        value: 1,
                        icon: const Icon(Icons.table_chart, size: 16),
                        label: Text(isArabic ? 'جدول الدول' : (isTurkish ? 'Ülkeler' : 'Leaderboard')),
                      ),
                    ],
                    selected: {_tabIndex},
                    onSelectionChanged: (set) {
                      setState(() {
                        _tabIndex = set.first;
                      });
                    },
                  ),
                  const SizedBox(width: AppSizes.space12),
                  IconButton(
                    icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: _tabIndex == 0 ? _buildGraphView(isArabic, isTurkish) : _buildTableView(isArabic, isTurkish),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGraphView(bool isArabic, bool isTurkish) {
    final ctrl = widget.controller;
    final history = ctrl.sirHistory;

    return Padding(
      padding: const EdgeInsets.all(AppSizes.space16),
      child: Column(
        children: [
          // Stat Counters Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatPill(
                  label: isArabic ? 'الأصحاء (S)' : (isTurkish ? 'Duyarlı (S)' : 'Susceptible (S)'),
                  value: '${((ctrl.totalHealthyPopulation / math.max(1, ctrl.totalWorldPopulation)) * 100).toStringAsFixed(1)}%',
                  color: const Color(0xFF38BDF8),
                ),
                _buildStatPill(
                  label: isArabic ? 'المصابون (I)' : (isTurkish ? 'Enfekte (I)' : 'Infected (I)'),
                  value: '${((ctrl.totalInfectedPopulation / math.max(1, ctrl.totalWorldPopulation)) * 100).toStringAsFixed(1)}%',
                  color: AppColors.presence,
                ),
                _buildStatPill(
                  label: isArabic ? 'المعطلون (D)' : (isTurkish ? 'Ölü / Kilit (D)' : 'Dead / Disabled (D)'),
                  value: '${((ctrl.totalDeadPopulation / math.max(1, ctrl.totalWorldPopulation)) * 100).toStringAsFixed(1)}%',
                  color: AppColors.textMuted,
                ),
                _buildStatPill(
                  label: isArabic ? 'اللقاح / الرقابة' : (isTurkish ? 'Tedavi / Gözetim' : 'Cure Progress'),
                  value: '${ctrl.cureProgress.toStringAsFixed(1)}%',
                  color: AppColors.oversight,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSizes.space16),

          // Graph Canvas
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(AppSizes.space12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: history.isEmpty
                  ? Center(child: Text(isArabic ? 'بانتظار بدء الأيام...' : 'Awaiting simulation ticks...'))
                  : CustomPaint(
                      size: Size.infinite,
                      painter: SirGraphPainter(history: history),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatPill({required String label, required String value, required Color color}) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _buildTableView(bool isArabic, bool isTurkish) {
    final ctrl = widget.controller;
    final regions = ctrl.state.regions.values.toList();

    regions.sort((a, b) {
      int cmp;
      switch (_sortField) {
        case 'name':
          cmp = a.name.compareTo(b.name);
          break;
        case 'pop':
          cmp = a.pop.compareTo(b.pop);
          break;
        case 'dead':
          final deadA = a.aiPresence * ctrl.state.globalVars.lossOfControl;
          final deadB = b.aiPresence * ctrl.state.globalVars.lossOfControl;
          cmp = deadA.compareTo(deadB);
          break;
        case 'infected':
        default:
          cmp = a.aiPresence.compareTo(b.aiPresence);
          break;
      }
      return _sortAscending ? cmp : -cmp;
    });

    return Padding(
      padding: const EdgeInsets.all(AppSizes.space16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: ListView.separated(
          itemCount: regions.length + 1,
          separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.cardBorder),
          itemBuilder: (context, idx) {
            if (idx == 0) {
              // Header with clickable sorting
              return Container(
                color: AppColors.surfaceElevated,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (_sortField == 'name') {
                              _sortAscending = !_sortAscending;
                            } else {
                              _sortField = 'name';
                              _sortAscending = true;
                            }
                          });
                        },
                        child: Row(
                          children: [
                            Text(
                              isArabic ? 'الدولة / المقاطعة' : (isTurkish ? 'Ülke / Bölge' : 'Region'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
                            ),
                            if (_sortField == 'name')
                              Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 12, color: AppColors.textSecondary),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (_sortField == 'pop') {
                              _sortAscending = !_sortAscending;
                            } else {
                              _sortField = 'pop';
                              _sortAscending = false;
                            }
                          });
                        },
                        child: Row(
                          children: [
                            Text(
                              isArabic ? 'السكان' : (isTurkish ? 'Nüfus' : 'Pop'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
                            ),
                            if (_sortField == 'pop')
                              Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 12, color: AppColors.textSecondary),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (_sortField == 'infected') {
                              _sortAscending = !_sortAscending;
                            } else {
                              _sortField = 'infected';
                              _sortAscending = false;
                            }
                          });
                        },
                        child: Row(
                          children: [
                            Text(
                              isArabic ? 'المصابون (I)' : (isTurkish ? 'Enfekte (I)' : 'Infected'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.presence),
                            ),
                            if (_sortField == 'infected')
                              Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 12, color: AppColors.presence),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (_sortField == 'dead') {
                              _sortAscending = !_sortAscending;
                            } else {
                              _sortField = 'dead';
                              _sortAscending = false;
                            }
                          });
                        },
                        child: Row(
                          children: [
                            Text(
                              isArabic ? 'المعطلون (D)' : (isTurkish ? 'Ölü (D)' : 'Dead / Cut'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textMuted),
                            ),
                            if (_sortField == 'dead')
                              Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward, size: 12, color: AppColors.textMuted),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        isArabic ? 'الموانئ والمطارات' : (isTurkish ? 'Ulaşım' : 'Ports'),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              );
            }

            final r = regions[idx - 1];
            final airClosed = ctrl.isAirportClosed(r);
            final seaClosed = ctrl.isSeaportClosed(r);

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      r.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.text),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${r.pop * 100}M',
                      style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${r.aiPresence.round()}%',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.presence),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${(r.aiPresence * (ctrl.state.globalVars.lossOfControl / 100.0)).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textMuted),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Row(
                      children: [
                        Icon(
                          Icons.flight,
                          size: 14,
                          color: airClosed ? AppColors.warning : AppColors.success,
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.directions_boat,
                          size: 14,
                          color: seaClosed ? AppColors.warning : AppColors.success,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class SirGraphPainter extends CustomPainter {
  SirGraphPainter({required this.history});

  final List<SirDataPoint> history;

  @override
  void paint(Canvas canvas, Size size) {
    if (history.isEmpty) return;

    // Grid lines
    final gridPaint = Paint()
      ..color = AppColors.cardBorder.withValues(alpha: 0.5)
      ..strokeWidth = 1.0;

    for (var i = 1; i <= 4; i++) {
      final y = size.height * (i / 4.0);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final maxDay = math.max(30, history.last.day).toDouble();

    final sPath = Path();
    final iPath = Path();
    final dPath = Path();
    final cPath = Path();

    for (var idx = 0; idx < history.length; idx++) {
      final p = history[idx];
      final x = (p.day / maxDay) * size.width;
      final yS = size.height - (p.susceptible / 100.0) * size.height;
      final yI = size.height - (p.infected / 100.0) * size.height;
      final yD = size.height - (p.dead / 100.0) * size.height;
      final yC = size.height - (p.cure / 100.0) * size.height;

      if (idx == 0) {
        sPath.moveTo(x, yS);
        iPath.moveTo(x, yI);
        dPath.moveTo(x, yD);
        cPath.moveTo(x, yC);
      } else {
        sPath.lineTo(x, yS);
        iPath.lineTo(x, yI);
        dPath.lineTo(x, yD);
        cPath.lineTo(x, yC);
      }
    }

    // Paint Susceptible line (Blue)
    canvas.drawPath(
      sPath,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Paint Infected line (Red)
    canvas.drawPath(
      iPath,
      Paint()
        ..color = AppColors.presence
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Paint Dead / Subverted line (Gray)
    canvas.drawPath(
      dPath,
      Paint()
        ..color = AppColors.textMuted
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Paint Cure line (Cyan dashed/glow)
    canvas.drawPath(
      cPath,
      Paint()
        ..color = AppColors.oversight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant SirGraphPainter oldDelegate) => true;
}
