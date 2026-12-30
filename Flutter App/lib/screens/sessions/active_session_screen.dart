import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/bowling_session.dart';
import '../../models/delivery.dart';
import '../../providers/settings_provider.dart';
import '../../services/profile_service.dart';
import '../../services/session_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/upload_dialog.dart';
import '../deliveries/delivery_detail_screen.dart';
import '../deliveries/delivery_form_screen.dart';
import '../videos/camera_screen.dart';
import 'session_detail_screen.dart';

/// The screen used while bowling: timer, deliveries, add delivery, record video, end session.
class ActiveSessionScreen extends StatefulWidget {
  const ActiveSessionScreen({super.key, required this.sessionId});

  final int sessionId;

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen> {
  SessionDetail? _detail;
  Object? _error;
  Timer? _timer;
  int _elapsed = 0;
  double? _careerBestBefore; // best speed before this screen opened (for PB alerts)
  bool _ending = false;

  @override
  void initState() {
    super.initState();
    _load(first: true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final d = _detail;
      if (d != null && mounted) setState(() => _elapsed = DateTime.now().difference(d.session.startTime).inSeconds);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool first = false}) async {
    final sessionService = context.read<SessionService>();
    final profileService = context.read<ProfileService>();
    try {
      final detail = await sessionService.get(widget.sessionId);
      if (first) {
        try {
          final stats = (await profileService.getProfile()).stats;
          _careerBestBefore = stats.bestSpeed;
        } catch (_) {}
      }
      if (!mounted) return;
      if (!detail.session.isActive) {
        // Already finished (e.g. on another device): show the summary instead.
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => SessionDetailScreen(sessionId: widget.sessionId)));
        return;
      }
      setState(() {
        _detail = detail;
        _error = null;
        _elapsed = DateTime.now().difference(detail.session.startTime).inSeconds;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _addDelivery() async {
    final saved = await Navigator.push<Delivery>(
      context,
      MaterialPageRoute(builder: (_) => DeliveryFormScreen(sessionId: widget.sessionId, videos: _detail?.videos ?? const [])),
    );
    if (saved == null || !mounted) return;
    final pbEnabled = context.read<SettingsProvider>().value(SettingsProvider.personalBest);
    if (pbEnabled && saved.speed != null && (_careerBestBefore == null || saved.speed! > _careerBestBefore!)) {
      if (_careerBestBefore != null) showMessage(context, 'New personal best speed: ${Fmt.speed(saved.speed)}!');
      _careerBestBefore = saved.speed;
    }
    await _load();
  }

  Future<void> _recordVideo() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => CameraScreen(sessionId: widget.sessionId)));
    await _load();
  }

  Future<void> _pickVideo() async {
    final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final uploaded = await uploadVideoWithProgress(context, sessionId: widget.sessionId, path: file.path, fileName: file.name);
    if (uploaded == null || !mounted) return;
    final runAi = await confirmDialog(
      context,
      title: 'Analyze with AI?',
      message: 'Run automated cricket-ball tracking and speed estimation on this video now?',
      confirm: 'Analyze with AI',
    );
    if (!mounted) return;
    if (runAi) {
      final analysis = await analyzeVideoWithProgress(context, videoId: uploaded.id);
      if (analysis != null && mounted) {
        if (!analysis.ballDetected) {
          showMessage(context, analysis.message, error: true);
        }
        await Navigator.push<Delivery>(
          context,
          MaterialPageRoute(
            builder: (_) => DeliveryFormScreen(
              sessionId: widget.sessionId,
              videos: [...?_detail?.videos, uploaded],
              initialAnalysis: analysis,
            ),
          ),
        );
      }
    }
    await _load();
  }

  Future<void> _endSession() async {
    final ok = await confirmDialog(
      context,
      title: 'End session?',
      message: 'The end time and final statistics will be saved. You can still edit deliveries afterwards, but not add new ones.',
      confirm: 'End session',
    );
    if (!ok || !mounted) return;
    setState(() => _ending = true);
    try {
      final finished = await context.read<SessionService>().finish(widget.sessionId);
      if (!mounted) return;
      if (context.read<SettingsProvider>().value(SettingsProvider.sessionSummary)) {
        await _showSummary(finished);
      }
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => SessionDetailScreen(sessionId: widget.sessionId)));
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _ending = false);
    }
  }

  Future<void> _showSummary(BowlingSession s) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Session complete'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InfoRow('Duration', Fmt.duration(s.durationSeconds)),
              InfoRow('Deliveries', '${s.totalDeliveries}'),
              InfoRow('Average speed', Fmt.speed(s.averageSpeed)),
              InfoRow('Best speed', Fmt.speed(s.bestSpeed)),
              InfoRow('Accuracy', Fmt.percent(s.accuracy)),
              InfoRow('Consistency', Fmt.consistency(s.consistencyScore)),
            ],
          ),
          actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('View details'))],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    return Scaffold(
      appBar: AppBar(title: Text(detail?.session.sessionName ?? 'Active session')),
      body: detail == null
          ? (_error != null ? ErrorView(error: _error!, onRetry: _load) : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(onRefresh: _load, child: _body(detail)),
      bottomNavigationBar: detail == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _addDelivery,
                  icon: const Icon(Icons.add),
                  label: const Text('Add delivery'),
                ),
              ),
            ),
    );
  }

  Widget _body(SessionDetail detail) {
    final s = detail.session;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AppCard(
          highlight: true,
          child: Column(
            children: [
              Row(children: [
                const Icon(Icons.fiber_manual_record, color: AppColors.red, size: 12),
                const SizedBox(width: 6),
                const Text('SESSION IN PROGRESS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: AppColors.textPrimary)),
                const Spacer(),
                Text(s.location ?? '', style: const TextStyle(fontSize: 12)),
              ]),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _BigNumber(label: 'Duration', value: Fmt.duration(_elapsed))),
                  Expanded(child: _BigNumber(label: 'Deliveries', value: '${s.totalDeliveries}')),
                  Expanded(child: _BigNumber(label: 'Avg km/h', value: Fmt.number(s.averageSpeed))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: OutlinedButton.icon(onPressed: _recordVideo, icon: const Icon(Icons.videocam_outlined), label: const Text('Record video'))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(onPressed: _pickVideo, icon: const Icon(Icons.video_library_outlined), label: const Text('Pick video'))),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.red, side: BorderSide(color: AppColors.red.withValues(alpha: 0.5))),
          onPressed: _ending ? null : _endSession,
          icon: const Icon(Icons.flag_outlined),
          label: const Text('End session'),
        ),
        if (detail.videos.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('${detail.videos.length} video(s) uploaded to this session', style: const TextStyle(fontSize: 12)),
        ],
        const SectionHeader('Deliveries'),
        if (detail.deliveries.isEmpty)
          const AppCard(
            child: EmptyState(
              icon: Icons.sports_baseball_outlined,
              title: 'No deliveries yet',
              message: 'Bowl a ball, then tap "Add delivery" to record its speed, line, length and result.',
            ),
          )
        else
          for (final d in detail.deliveries.reversed) DeliveryListTile(
            delivery: d,
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => DeliveryDetailScreen(deliveryId: d.id)));
              await _load();
            },
          ),
        const SizedBox(height: 70),
      ],
    );
  }
}

class _BigNumber extends StatelessWidget {
  const _BigNumber({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
        Text(label, style: const TextStyle(fontSize: 11)),
      ]);
}

/// Compact row for a delivery, used in active session and session detail.
class DeliveryListTile extends StatelessWidget {
  const DeliveryListTile({super.key, required this.delivery, required this.onTap});

  final Delivery delivery;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = delivery;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(10)),
              child: Text('#${d.deliveryNumber}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${d.length} · ${d.line}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  Text(
                    [Fmt.speed(d.speed), if (d.outcome != null) d.outcome!, if (d.batsmanBeaten) 'Beaten'].join(' · '),
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(d.qualityScore.toStringAsFixed(0), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.forScore(d.qualityScore))),
                const Text('quality', style: TextStyle(fontSize: 10)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
