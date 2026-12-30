import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/delivery.dart';
import '../../models/video_info.dart';
import '../../services/delivery_service.dart';
import '../../services/video_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';
import '../../widgets/pitch_picker.dart';
import '../../widgets/score_meter.dart';
import '../reports/scoring_rules_screen.dart';
import '../videos/video_player_screen.dart';
import 'delivery_form_screen.dart';

class DeliveryDetailScreen extends StatefulWidget {
  const DeliveryDetailScreen({super.key, required this.deliveryId});

  final int deliveryId;

  @override
  State<DeliveryDetailScreen> createState() => _DeliveryDetailScreenState();
}

class _DeliveryDetailScreenState extends State<DeliveryDetailScreen> {
  int _reloadToken = 0;

  Future<void> _edit(Delivery d) async {
    List<VideoInfo> videos = const [];
    try {
      videos = await context.read<VideoService>().list(d.sessionId);
    } catch (_) {}
    if (!mounted) return;
    final saved = await Navigator.push<Delivery>(
      context,
      MaterialPageRoute(builder: (_) => DeliveryFormScreen(sessionId: d.sessionId, existing: d, videos: videos)),
    );
    if (saved != null && mounted) setState(() => _reloadToken++);
  }

  Future<void> _delete(Delivery d) async {
    final ok = await confirmDialog(context, title: 'Delete delivery #${d.deliveryNumber}?', message: 'The session statistics will be recalculated.', confirm: 'Delete', danger: true);
    if (!ok || !mounted) return;
    try {
      await context.read<DeliveryService>().delete(d.id);
      if (!mounted) return;
      showMessage(context, 'Delivery deleted.');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _playVideo(int videoId) async {
    try {
      final video = await context.read<VideoService>().get(videoId);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => VideoPlayerScreen.remote(video: video)));
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = context.read<DeliveryService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Delivery details')),
      body: AsyncView<Delivery>(
        key: ValueKey(_reloadToken),
        load: () => service.get(widget.deliveryId),
        builder: (context, d, reload) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Delivery #${d.deliveryNumber}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.textPrimary)),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('BOWLING SPEED', style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(d.speed == null ? '-' : d.speed!.toStringAsFixed(1), style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: AppColors.textPrimary, height: 1)),
                    const SizedBox(width: 6),
                    const Padding(padding: EdgeInsets.only(bottom: 6), child: Text('km/h')),
                    const Spacer(),
                    if (d.speedSource != null)
                      Tag(
                        d.isSpeedAiTracked
                            ? 'AI Tracked'
                            : (d.isSpeedCalculated ? 'Calculated' : 'Manually entered'),
                        color: d.isSpeedAiTracked
                            ? AppColors.green
                            : (d.isSpeedCalculated ? AppColors.blue : AppColors.green),
                      ),
                  ]),
                  if ((d.isSpeedCalculated || d.isSpeedAiTracked) && d.distance != null && d.deliveryTime != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${d.distance} m ÷ ${d.deliveryTime} s × 3.6 = ${d.speed!.toStringAsFixed(2)} km/h'
                        '${d.isSpeedAiTracked ? ' (from video tracking)' : ''}',
                      ),
                    ),
                  if (d.speed == null) const Padding(padding: EdgeInsets.only(top: 8), child: Text('No speed was recorded for this delivery.')),
                ],
              ),
            ),
            const SectionHeader('Scores'),
            AppCard(
              child: Column(children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ScoreMeter(label: 'Delivery Quality', value: d.qualityScore, caption: 'rule-based'),
                    ScoreMeter(label: 'Wicket Threat', value: d.threatScore, caption: 'indicator only'),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Project-defined indicators calculated from the values you entered. The Wicket Threat Score is not a prediction of a wicket.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScoringRulesScreen())),
                  child: const Text('How are these calculated?'),
                ),
              ]),
            ),
            const SectionHeader('Delivery information'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(children: [
                InfoRow('Delivery number', '#${d.deliveryNumber}'),
                InfoRow(
                  'Swing angle',
                  d.swingAngle == null ? 'Not measured' : '${d.swingAngle!.toStringAsFixed(1)}°',
                  badge: d.swingAngle == null ? null : (d.isSpeedAiTracked ? 'AI' : 'manual'),
                ),
                InfoRow('Line', d.line),
                InfoRow('Length', d.length),
                InfoRow('Pitch location', d.pitchLocation ?? 'Not recorded'),
                InfoRow('Accurate', d.isAccurate ? 'Yes' : 'No'),
                InfoRow('Hit target', d.hitTarget ? 'Yes' : 'No'),
                InfoRow('Batter beaten', d.batsmanBeaten ? 'Yes' : 'No'),
                InfoRow('Outcome', d.outcome ?? 'Not recorded'),
                InfoRow('Recorded at', Fmt.dateTime(d.createdAt)),
              ]),
            ),
            if (d.pitchX != null) ...[
              const SectionHeader('Pitch map'),
              AppCard(child: PitchPicker(x: d.pitchX, y: d.pitchY, height: 300)),
            ],
            const SectionHeader('Video'),
            if (d.videoId == null)
              const AppCard(child: Text('No video linked. Edit the delivery to attach one.'))
            else
              OutlinedButton.icon(onPressed: () => _playVideo(d.videoId!), icon: const Icon(Icons.play_circle_outline), label: const Text('Play delivery video')),
            if (d.notes != null) ...[
              const SectionHeader('Notes'),
              AppCard(child: Text(d.notes!, style: const TextStyle(color: AppColors.textPrimary))),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: () => _edit(d), icon: const Icon(Icons.edit), label: Text('Edit delivery #${d.deliveryNumber}')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
              onPressed: () => _delete(d),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete delivery'),
            ),
          ],
        ),
      ),
    );
  }
}
