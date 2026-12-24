import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/report_models.dart';
import '../../services/report_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/cs_logo.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/session_tile.dart';
import '../reports/scoring_rules_screen.dart';
import '../sessions/active_session_screen.dart';
import '../sessions/new_session_screen.dart';
import '../sessions/session_detail_screen.dart';
import '../settings/settings_screen.dart';

/// Home dashboard. Every number comes from GET /dashboard/summary.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenTab});

  final void Function(int tab) onOpenTab;

  @override
  Widget build(BuildContext context) {
    final reports = context.read<ReportService>();
    return Scaffold(
      appBar: AppBar(
        title: const CsLogo(size: 22),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: AsyncView<DashboardSummary>(
        load: reports.dashboard,
        builder: (context, data, reload) => RefreshIndicator(
          onRefresh: reload,
          child: _DashboardBody(data: data, reload: reload, onOpenTab: onOpenTab),
        ),
      ),
    );
  }
}

class _DashboardBody extends StatefulWidget {
  const _DashboardBody({required this.data, required this.reload, required this.onOpenTab});

  final DashboardSummary data;
  final Future<void> Function() reload;
  final void Function(int) onOpenTab;

  @override
  State<_DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends State<_DashboardBody> {
  String _metric = 'speed';

  Future<void> _push(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    await widget.reload();
  }

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'Good morning' : (h < 17 ? 'Good afternoon' : 'Good evening');
  }

  List<ChartPoint> _chartPoints() {
    final points = <ChartPoint>[];
    for (final p in widget.data.chart) {
      final value = switch (_metric) {
        'accuracy' => p.accuracy,
        'consistency' => p.consistencyScore,
        _ => p.averageSpeed,
      };
      if (value != null) points.add(ChartPoint(Fmt.shortDate(p.startTime), value));
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final stats = d.stats;
    final firstName = d.fullName.split(' ').first;
    final profileBits = [d.bowlingArm, d.bowlingStyle, if (d.age != null) '${d.age} yrs'].whereType<String>().toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        // Welcome + profile summary
        AppCard(
          child: Row(
            children: [
              ProfileAvatar(name: d.fullName, hasPhoto: d.hasProfilePicture, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$_greeting,', style: const TextStyle(fontSize: 13)),
                    Text(firstName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
                    const SizedBox(height: 4),
                    profileBits.isEmpty
                        ? GestureDetector(
                            onTap: () => widget.onOpenTab(3),
                            child: const Text('Complete your bowler profile ›', style: TextStyle(color: AppColors.green, fontWeight: FontWeight.w600)),
                          )
                        : Text(profileBits.join(' · '), style: const TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (d.activeSession != null) ...[
          AppCard(
            highlight: true,
            onTap: () => _push(ActiveSessionScreen(sessionId: d.activeSession!.id)),
            child: Row(
              children: [
                const Icon(Icons.fiber_manual_record, color: AppColors.amber, size: 14),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Session in progress: ${d.activeSession!.sessionName}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      Text('${d.activeSession!.totalDeliveries} deliveries recorded · tap to continue'),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.green),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        FilledButton.icon(
          onPressed: () => _push(const NewSessionScreen()),
          icon: const Icon(Icons.sports_cricket),
          label: const Text('Start New Bowling Session'),
        ),
        const SectionHeader('Your statistics'),
        StatGrid(children: [
          StatTile(label: 'Total sessions', value: '${stats.totalSessions}', icon: Icons.event_note),
          StatTile(label: 'Total deliveries', value: '${stats.totalDeliveries}', icon: Icons.sports_baseball_outlined),
          StatTile(label: 'Average speed', value: Fmt.speed(stats.averageSpeed), icon: Icons.speed),
          StatTile(label: 'Best speed', value: Fmt.speed(stats.bestSpeed), icon: Icons.emoji_events_outlined, valueColor: AppColors.amber),
          StatTile(
            label: 'Consistency score',
            value: Fmt.consistency(stats.consistencyScore),
            icon: Icons.stacked_line_chart,
            valueColor: stats.consistencyScore == null ? AppColors.textMuted : AppColors.forScore(stats.consistencyScore),
          ),
          StatTile(label: 'Accuracy', value: Fmt.percent(stats.accuracy), icon: Icons.gps_fixed),
        ]),
        const SectionHeader('Performance overview'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'speed', label: Text('Speed')),
                  ButtonSegment(value: 'accuracy', label: Text('Accuracy')),
                  ButtonSegment(value: 'consistency', label: Text('Consistency')),
                ],
                selected: {_metric},
                onSelectionChanged: (s) => setState(() => _metric = s.first),
              ),
              const SizedBox(height: 16),
              TrendLineChart(
                points: _chartPoints(),
                unit: _metric == 'speed' ? ' km/h' : (_metric == 'accuracy' ? '%' : ''),
                fixedMin: _metric == 'speed' ? null : 0,
                fixedMax: _metric == 'speed' ? null : 100,
              ),
              const SizedBox(height: 6),
              const Text('Last 10 sessions that have deliveries', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
        SectionHeader('Recent sessions', action: 'View all', onAction: () => widget.onOpenTab(1)),
        if (d.recentSessions.isEmpty)
          const AppCard(
            child: EmptyState(
              icon: Icons.sports_cricket,
              title: 'No sessions yet',
              message: 'Start your first bowling session to see your statistics here.',
            ),
          )
        else
          for (final s in d.recentSessions)
            SessionTile(
              session: s,
              onTap: () => _push(s.isActive ? ActiveSessionScreen(sessionId: s.id) : SessionDetailScreen(sessionId: s.id)),
            ),
        const SectionHeader('Quick navigation'),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.05,
          children: [
            _QuickLink(Icons.add_circle_outline, 'New session', () => _push(const NewSessionScreen())),
            _QuickLink(Icons.history, 'History', () => widget.onOpenTab(1)),
            _QuickLink(Icons.insights, 'Reports', () => widget.onOpenTab(2)),
            _QuickLink(Icons.person_outline, 'Profile', () => widget.onOpenTab(3)),
            _QuickLink(Icons.calculate_outlined, 'How scores work', () => _push(const ScoringRulesScreen())),
            _QuickLink(Icons.settings_outlined, 'Settings', () => _push(const SettingsScreen())),
          ],
        ),
      ],
    );
  }
}

class _QuickLink extends StatelessWidget {
  const _QuickLink(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.green, size: 26),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
