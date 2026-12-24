import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/bowling_session.dart';
import '../../models/report_models.dart';
import '../../services/report_service.dart';
import '../../services/session_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';

/// Side-by-side comparison of two sessions (GET /reports/session-comparison).
class CompareSessionsScreen extends StatefulWidget {
  const CompareSessionsScreen({super.key});

  @override
  State<CompareSessionsScreen> createState() => _CompareSessionsScreenState();
}

class _CompareSessionsScreenState extends State<CompareSessionsScreen> {
  int? _a;
  int? _b;
  SessionComparison? _result;
  bool _loading = false;

  Future<List<BowlingSession>> _loadSessions() async {
    final sessions = (await context.read<SessionService>().list()).where((s) => s.totalDeliveries > 0).toList();
    if (sessions.length >= 2 && _a == null && _b == null) {
      _b = sessions[0].id; // most recent
      _a = sessions[1].id;
      WidgetsBinding.instance.addPostFrameCallback((_) => _compare());
    }
    return sessions;
  }

  Future<void> _compare() async {
    if (_a == null || _b == null) return;
    if (_a == _b) {
      showMessage(context, 'Choose two different sessions.', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final r = await context.read<ReportService>().compare(_a!, _b!);
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Compare sessions')),
      body: AsyncView<List<BowlingSession>>(
        load: _loadSessions,
        builder: (context, sessions, reload) {
          if (sessions.length < 2) {
            return const EmptyState(icon: Icons.compare_arrows, title: 'Need two sessions', message: 'Record deliveries in at least two sessions to compare them.');
          }
          return ListView(padding: const EdgeInsets.all(16), children: [
            _picker('Session A', _a, sessions, AppColors.textMuted, (v) => setState(() => _a = v)),
            const SizedBox(height: 12),
            _picker('Session B', _b, sessions, AppColors.green, (v) => setState(() => _b = v)),
            const SizedBox(height: 14),
            FilledButton.icon(onPressed: _loading ? null : _compare, icon: _loading ? const ButtonSpinner() : const Icon(Icons.compare_arrows), label: const Text('Compare')),
            if (_result != null) ..._resultWidgets(_result!),
          ]);
        },
      ),
    );
  }

  Widget _picker(String label, int? value, List<BowlingSession> sessions, Color color, ValueChanged<int?> onChanged) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(Icons.circle, color: color, size: 14)),
      items: [
        for (final s in sessions)
          DropdownMenuItem(value: s.id, child: Text('${s.sessionName} · ${Fmt.date(s.startTime)}', overflow: TextOverflow.ellipsis)),
      ],
      onChanged: onChanged,
    );
  }

  List<Widget> _resultWidgets(SessionComparison r) {
    final rows = <(String, String, double? Function(SessionPoint), String Function(double?), bool)>[
      ('Deliveries', 'total_deliveries', (p) => p.totalDeliveries.toDouble(), (v) => v == null ? '-' : v.toStringAsFixed(0), true),
      ('Average speed', 'average_speed', (p) => p.averageSpeed, Fmt.speed, true),
      ('Best speed', 'best_speed', (p) => p.bestSpeed, Fmt.speed, true),
      ('Accuracy', 'accuracy', (p) => p.accuracy, Fmt.percent, true),
      ('Consistency', 'consistency_score', (p) => p.consistencyScore, Fmt.consistency, true),
      ('Avg quality', 'average_quality_score', (p) => p.averageQualityScore, Fmt.score, true),
      ('Avg wicket threat', 'average_threat_score', (p) => p.averageThreatScore, Fmt.score, true),
    ];
    final chartMetrics = [
      ('Accuracy', r.a.accuracy, r.b.accuracy),
      ('Consist.', r.a.consistencyScore, r.b.consistencyScore),
      ('Quality', r.a.averageQualityScore, r.b.averageQualityScore),
      ('Threat', r.a.averageThreatScore, r.b.averageThreatScore),
    ];
    return [
      const SectionHeader('Results'),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Table(
          columnWidths: const {0: FlexColumnWidth(1.4), 1: FlexColumnWidth(), 2: FlexColumnWidth(), 3: FlexColumnWidth(0.8)},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            const TableRow(children: [_Cell('Metric', header: true), _Cell('A', header: true), _Cell('B', header: true), _Cell('Change', header: true)]),
            for (final row in rows)
              TableRow(children: [
                _Cell(row.$1),
                _Cell(row.$4(row.$3(r.a))),
                _Cell(row.$4(row.$3(r.b))),
                _Cell(
                  r.differences[row.$2] == null ? '-' : '${r.differences[row.$2]! > 0 ? '+' : ''}${r.differences[row.$2]!.toStringAsFixed(1)}',
                  color: (r.differences[row.$2] ?? 0) > 0 ? AppColors.green : ((r.differences[row.$2] ?? 0) < 0 ? AppColors.red : null),
                ),
              ]),
          ],
        ),
      ),
      const SizedBox(height: 14),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Scores (0-100): grey = A, green = B', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 14),
          SimpleBarChart(
            maxY: 100,
            secondPoints: [for (final m in chartMetrics) ChartPoint(m.$1, m.$2 ?? 0)],
            points: [for (final m in chartMetrics) ChartPoint(m.$1, m.$3 ?? 0)],
          ),
          const SizedBox(height: 6),
          const Text('A missing value (e.g. Insufficient Data for consistency) is drawn as 0.', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ]),
      ),
    ];
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.header = false, this.color});

  final String text;
  final bool header;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Text(
          text,
          style: TextStyle(
            fontSize: header ? 11 : 13,
            fontWeight: header ? FontWeight.w800 : FontWeight.w600,
            color: color ?? (header ? AppColors.textMuted : AppColors.textPrimary),
          ),
        ),
      );
}
