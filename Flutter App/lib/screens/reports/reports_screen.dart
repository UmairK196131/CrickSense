import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/report_models.dart';
import '../../services/report_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../deliveries/delivery_detail_screen.dart';
import 'compare_sessions_screen.dart';
import 'scoring_rules_screen.dart';

/// Performance reports built from GET /reports/overview.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTimeRange? _range;
  int _reloadToken = 0;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 5), lastDate: now, initialDateRange: _range);
    if (picked != null) {
      setState(() {
        _range = picked;
        _reloadToken++;
      });
    }
  }

  Future<void> _exportPdf() async {
    try {
      showMessage(context, 'Preparing PDF report…');
      final bytes = await context.read<ReportService>().overallPdf();
      await Printing.sharePdf(bytes: bytes, filename: 'cricksense-report.pdf');
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<ReportService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Performance reports'),
        actions: [
          IconButton(tooltip: 'Export PDF', icon: const Icon(Icons.picture_as_pdf_outlined), onPressed: _exportPdf),
          IconButton(
            tooltip: 'How scores are calculated',
            icon: const Icon(Icons.help_outline),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScoringRulesScreen())),
          ),
        ],
      ),
      body: AsyncView<ReportOverview>(
        key: ValueKey(_reloadToken),
        load: () => service.overview(from: _range?.start, to: _range?.end),
        builder: (context, data, reload) => RefreshIndicator(onRefresh: reload, child: _body(data)),
      ),
    );
  }

  Widget _filterBar() => Row(children: [
        ActionChip(
          avatar: const Icon(Icons.date_range, size: 18),
          label: Text(_range == null ? 'All time' : '${Fmt.date(_range!.start)} – ${Fmt.date(_range!.end)}'),
          onPressed: _pickRange,
        ),
        if (_range != null) ...[
          const SizedBox(width: 8),
          ActionChip(label: const Text('Clear'), onPressed: () => setState(() {
                _range = null;
                _reloadToken++;
              })),
        ],
      ]);

  List<ChartPoint> _series(List<SessionPoint> sessions, double? Function(SessionPoint) pick) => [
        for (final s in sessions)
          if (pick(s) != null) ChartPoint(Fmt.shortDate(s.startTime), pick(s)!),
      ];

  Widget _body(ReportOverview data) {
    if (!data.hasData) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        _filterBar(),
        const SizedBox(height: 60),
        const EmptyState(
          icon: Icons.insights,
          title: 'Not enough data yet',
          message: 'Reports appear after you record deliveries. Start a session and add a few deliveries first.',
        ),
      ]);
    }
    final o = data.overall;
    final s = data.sessions;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        _filterBar(),
        const SectionHeader('Overall statistics'),
        StatGrid(children: [
          StatTile(label: 'Sessions', value: '${o.totalSessions}', icon: Icons.event_note),
          StatTile(label: 'Deliveries', value: '${o.totalDeliveries}', icon: Icons.sports_baseball_outlined, caption: '${o.speedRecords} with a speed'),
          StatTile(label: 'Average speed', value: Fmt.speed(o.averageSpeed), icon: Icons.speed),
          StatTile(label: 'Best speed', value: Fmt.speed(o.bestSpeed), icon: Icons.emoji_events_outlined, valueColor: AppColors.amber),
          StatTile(label: 'Accuracy', value: Fmt.percent(o.accuracy), icon: Icons.gps_fixed),
          StatTile(label: 'Consistency', value: Fmt.consistency(o.consistencyScore), icon: Icons.stacked_line_chart),
          StatTile(label: 'Avg quality', value: Fmt.score(o.averageQualityScore), icon: Icons.star_outline, valueColor: AppColors.forScore(o.averageQualityScore)),
          StatTile(label: 'Avg wicket threat', value: Fmt.score(o.averageThreatScore), icon: Icons.bolt_outlined, valueColor: AppColors.forScore(o.averageThreatScore)),
          StatTile(label: 'Batter beaten', value: '${o.batsmanBeatenCount}', icon: Icons.sports_cricket),
          StatTile(label: 'Target hit', value: '${o.targetHitCount}', icon: Icons.adjust),
        ]),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompareSessionsScreen())),
          icon: const Icon(Icons.compare_arrows),
          label: const Text('Compare two sessions'),
        ),
        _ChartCard(title: 'Bowling speed (average per session, km/h)', child: TrendLineChart(points: _series(s, (p) => p.averageSpeed), unit: ' km/h')),
        _ChartCard(title: 'Best speed per session (km/h)', child: TrendLineChart(points: _series(s, (p) => p.bestSpeed), unit: ' km/h', color: AppColors.amber)),
        _ChartCard(title: 'Accuracy (%)', child: TrendLineChart(points: _series(s, (p) => p.accuracy), unit: '%', fixedMin: 0, fixedMax: 100, color: AppColors.blue)),
        _ChartCard(
          title: 'Consistency score',
          note: 'Sessions with fewer than 3 speed records have no consistency score and are skipped.',
          child: TrendLineChart(points: _series(s, (p) => p.consistencyScore), fixedMin: 0, fixedMax: 100),
        ),
        _ChartCard(title: 'Delivery Quality Score (average)', child: TrendLineChart(points: _series(s, (p) => p.averageQualityScore), fixedMin: 0, fixedMax: 100)),
        _ChartCard(
          title: 'Wicket Threat Score (average)',
          note: 'Project-defined indicator, not a wicket prediction.',
          child: TrendLineChart(points: _series(s, (p) => p.averageThreatScore), fixedMin: 0, fixedMax: 100, color: AppColors.red),
        ),
        _ChartCard(
          title: 'Session-wise deliveries',
          child: SimpleBarChart(points: [for (final p in s) ChartPoint(Fmt.shortDate(p.startTime), p.totalDeliveries.toDouble())]),
        ),
        _ChartCard(
          title: 'Line distribution',
          child: SimpleBarChart(
            rotateLabels: true,
            points: [for (final e in data.lineDistribution.entries) ChartPoint(_short(e.key), e.value.toDouble())],
          ),
        ),
        _ChartCard(
          title: 'Length distribution',
          child: SimpleBarChart(
            rotateLabels: true,
            color: AppColors.blue,
            points: [for (final e in data.lengthDistribution.entries) ChartPoint(_short(e.key), e.value.toDouble())],
          ),
        ),
        const SectionHeader('Best deliveries'),
        _BestTile(title: 'Best delivery (highest quality)', d: data.best.bestQuality, value: (d) => 'Quality ${d.qualityScore.toStringAsFixed(0)}'),
        _BestTile(title: 'Fastest delivery', d: data.best.fastest, value: (d) => Fmt.speed(d.speed)),
        _BestTile(title: 'Highest wicket threat', d: data.best.highestThreat, value: (d) => 'Threat ${d.threatScore.toStringAsFixed(0)}'),
      ],
    );
  }

  static String _short(String label) => const {
        'Wide Outside Off': 'Wide off',
        'Outside Off': 'Out. off',
        'Off Stump': 'Off',
        'Middle Stump': 'Middle',
        'Leg Stump': 'Leg',
        'Outside Leg': 'Out. leg',
        'Full Length': 'Full',
        'Good Length': 'Good',
        'Short of Good Length': 'Short/good',
        'Short Ball': 'Short',
      }[label] ??
      label;
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child, this.note});

  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 14),
          child,
          if (note != null) ...[const SizedBox(height: 8), Text(note!, style: const TextStyle(fontSize: 11, color: AppColors.textMuted))],
        ]),
      ),
    );
  }
}

class _BestTile extends StatelessWidget {
  const _BestTile({required this.title, required this.d, required this.value});

  final String title;
  final DeliverySummary? d;
  final String Function(DeliverySummary) value;

  @override
  Widget build(BuildContext context) {
    final item = d;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: item == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => DeliveryDetailScreen(deliveryId: item.id))),
        child: Row(children: [
          const Icon(Icons.emoji_events_outlined, color: AppColors.amber),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 12)),
              Text(
                item == null ? 'No data' : '${value(item)} · #${item.deliveryNumber} · ${item.length}, ${item.line}',
                style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
              ),
              if (item != null) Text('${item.sessionName} · ${Fmt.date(item.sessionDate)}', style: const TextStyle(fontSize: 12)),
            ]),
          ),
          if (item != null) const Icon(Icons.chevron_right),
        ]),
      ),
    );
  }
}
