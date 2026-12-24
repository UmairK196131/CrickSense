import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/validators.dart';
import '../../models/bowling_session.dart';
import '../../models/video_info.dart';
import '../../services/session_service.dart';
import '../../services/video_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/pitch_picker.dart';
import '../deliveries/delivery_detail_screen.dart';
import '../videos/video_player_screen.dart';
import 'active_session_screen.dart';

/// Full summary of one session: statistics, charts, deliveries and videos.
class SessionDetailScreen extends StatefulWidget {
  const SessionDetailScreen({super.key, required this.sessionId});

  final int sessionId;

  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  SessionDetail? _latest;
  int _reloadToken = 0;

  void _reload() => setState(() => _reloadToken++);

  Future<void> _exportPdf() async {
    try {
      showMessage(context, 'Preparing PDF report…');
      final bytes = await context.read<SessionService>().pdf(widget.sessionId);
      await Printing.sharePdf(bytes: bytes, filename: 'cricksense-session-${widget.sessionId}.pdf');
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _edit(BowlingSession s) async {
    final name = TextEditingController(text: s.sessionName);
    final location = TextEditingController(text: s.location ?? '');
    final notes = TextEditingController(text: s.notes ?? '');
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Edit session'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(controller: name, validator: (v) => Validators.required(v, 'Name'), decoration: const InputDecoration(labelText: 'Session name')),
              const SizedBox(height: 12),
              TextFormField(controller: location, decoration: const InputDecoration(labelText: 'Location')),
              const SizedBox(height: 12),
              TextFormField(controller: notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Notes')),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(context, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      try {
        await context.read<SessionService>().update(s.id, name: name.text, location: location.text, notes: notes.text);
        if (mounted) {
          showMessage(context, 'Session updated.');
          _reload();
        }
      } catch (e) {
        if (mounted) showMessage(context, e.toString(), error: true);
      }
    }
    name.dispose();
    location.dispose();
    notes.dispose();
  }

  Future<void> _delete(BowlingSession s) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete session?',
      message: 'This permanently deletes "${s.sessionName}", its deliveries and its videos.',
      confirm: 'Delete',
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.read<SessionService>().delete(s.id);
      if (!mounted) return;
      showMessage(context, 'Session deleted.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _deleteVideo(VideoInfo v) async {
    final ok = await confirmDialog(context, title: 'Delete video?', message: v.displayName, confirm: 'Delete', danger: true);
    if (!ok || !mounted) return;
    try {
      await context.read<VideoService>().delete(v.id);
      if (mounted) _reload();
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<SessionService>();
    final s = _latest?.session;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Session details'),
        actions: s == null
            ? null
            : [
                IconButton(tooltip: 'Export PDF', icon: const Icon(Icons.picture_as_pdf_outlined), onPressed: _exportPdf),
                PopupMenuButton<String>(
                  onSelected: (v) => v == 'edit' ? _edit(s) : _delete(s),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit session')),
                    PopupMenuItem(value: 'delete', child: Text('Delete session', style: TextStyle(color: AppColors.red))),
                  ],
                ),
              ],
      ),
      body: AsyncView<SessionDetail>(
        key: ValueKey(_reloadToken), // a new key reloads the data
        load: () async {
          final detail = await service.get(widget.sessionId);
          // Keep a copy so the app bar actions (edit/delete) know the session.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _latest = detail);
          });
          return detail;
        },
        builder: (context, detail, reload) => RefreshIndicator(onRefresh: () async => _reload(), child: _body(detail)),
      ),
    );
  }

  Widget _body(SessionDetail detail) {
    final s = detail.session;
    final withSpeed = detail.deliveries.where((d) => d.speed != null).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Expanded(child: Text(s.sessionName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textPrimary))),
          Tag(s.isActive ? 'Active' : 'Completed', color: s.isActive ? AppColors.amber : AppColors.green),
        ]),
        const SizedBox(height: 6),
        Text([
          Fmt.dateTime(s.startTime),
          if (s.endTime != null) 'ended ${Fmt.time(s.endTime!)}',
          'duration ${Fmt.duration(s.durationSeconds)}',
        ].join(' · ')),
        if (s.location != null || s.bowlingStyle != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text([s.location, s.bowlingArm, s.bowlingStyle].whereType<String>().join(' · ')),
          ),
        if (s.notes != null) ...[const SizedBox(height: 8), Text(s.notes!, style: const TextStyle(fontStyle: FontStyle.italic))],
        if (s.isActive) ...[
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ActiveSessionScreen(sessionId: s.id))),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Continue session'),
          ),
        ],
        const SectionHeader('Statistics'),
        StatGrid(children: [
          StatTile(label: 'Deliveries', value: '${s.totalDeliveries}', icon: Icons.sports_baseball_outlined),
          StatTile(label: 'Average speed', value: Fmt.speed(s.averageSpeed), icon: Icons.speed),
          StatTile(label: 'Best speed', value: Fmt.speed(s.bestSpeed), icon: Icons.emoji_events_outlined, valueColor: AppColors.amber),
          StatTile(label: 'Accuracy', value: Fmt.percent(s.accuracy), icon: Icons.gps_fixed),
          StatTile(label: 'Consistency', value: Fmt.consistency(s.consistencyScore), icon: Icons.stacked_line_chart),
          StatTile(label: 'Avg quality score', value: Fmt.score(s.averageQualityScore), icon: Icons.star_outline, valueColor: AppColors.forScore(s.averageQualityScore)),
          StatTile(label: 'Avg wicket threat', value: Fmt.score(s.averageThreatScore), icon: Icons.bolt_outlined, valueColor: AppColors.forScore(s.averageThreatScore)),
          StatTile(label: 'Videos', value: '${s.videoCount}', icon: Icons.videocam_outlined),
        ]),
        if (withSpeed.isNotEmpty) ...[
          const SectionHeader('Speed by delivery (km/h)'),
          AppCard(child: SimpleBarChart(points: [for (final d in withSpeed) ChartPoint('#${d.deliveryNumber}', d.speed!)])),
        ],
        if (detail.deliveries.any((d) => d.pitchX != null)) ...[
          const SectionHeader('Pitch map'),
          AppCard(
            child: PitchPicker(
              height: 300,
              otherPoints: [for (final d in detail.deliveries) if (d.pitchX != null) Offset(d.pitchX!, d.pitchY!)],
            ),
          ),
        ],
        const SectionHeader('Deliveries'),
        if (detail.deliveries.isEmpty)
          const AppCard(child: EmptyState(icon: Icons.sports_baseball_outlined, title: 'No deliveries recorded'))
        else
          for (final d in detail.deliveries)
            DeliveryListTile(
              delivery: d,
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => DeliveryDetailScreen(deliveryId: d.id)));
                _reload();
              },
            ),
        const SectionHeader('Videos'),
        if (detail.videos.isEmpty)
          const AppCard(child: Text('No videos uploaded for this session.'))
        else
          for (final v in detail.videos)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerScreen.remote(video: v))),
                child: Row(children: [
                  const Icon(Icons.play_circle_outline, color: AppColors.green, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(v.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
                      Text('${Fmt.fileSize(v.fileSize)} · uploaded ${Fmt.dateTime(v.createdAt)}', style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
                  IconButton(tooltip: 'Delete video', icon: const Icon(Icons.delete_outline), onPressed: () => _deleteVideo(v)),
                ]),
              ),
            ),
      ],
    );
  }
}
