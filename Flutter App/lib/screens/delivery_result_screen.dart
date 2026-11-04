import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/delivery.dart';
import '../models/session.dart';
import '../widgets/pitch_map_canvas.dart';
import '../widgets/speed_badge.dart';
import '../widgets/ai_coach_card.dart';
import 'camera_screen.dart';

class DeliveryResultScreen extends StatelessWidget {
  final Delivery delivery;
  final BowlingSession? session;

  const DeliveryResultScreen({
    super.key,
    required this.delivery,
    this.session,
  });

  @override
  Widget build(BuildContext context) {
    final overNum = ((delivery.deliveryNumber - 1) ~/ 6) + 1;
    final ballInOver = ((delivery.deliveryNumber - 1) % 6) + 1;

    return Scaffold(
      backgroundColor: CrickSenseColors.bgMain,
      appBar: AppBar(
        backgroundColor: CrickSenseColors.bgMain,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delivery #${delivery.deliveryNumber}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: CrickSenseColors.textPrimary,
              ),
            ),
            Text(
              'Over $overNum.$ballInOver • ${session?.title ?? "Practice Spell"}',
              style: const TextStyle(
                fontSize: 12,
                color: CrickSenseColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          // Completed Status Pill
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: CrickSenseColors.primaryGreen.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: CrickSenseColors.primaryGreen.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: CrickSenseColors.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'ANALYZED',
                  style: TextStyle(
                    color: CrickSenseColors.primaryGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Release Speed Hero Badge
            SpeedBadge(
              speedKph: delivery.releaseSpeedKph,
              speedMph: delivery.releaseSpeedMph,
              swingDeviationDeg: delivery.swingDeviationDeg,
            ),

            const SizedBox(height: 16),

            // 2. Line & Length Classification Badges
            _buildClassificationRow(),

            const SizedBox(height: 20),

            // 3. 2D Pitch Landing Zone Map
            _buildPitchSectionHeader(),
            const SizedBox(height: 10),
            PitchMapWidget(
              pitchX: delivery.pitchX,
              pitchY: delivery.pitchY,
              lengthClassification: delivery.lengthClassification,
              lineClassification: delivery.lineClassification,
              height: 380,
            ),

            const SizedBox(height: 24),

            // 4. Precision Telemetry Metrics Grid
            _buildTelemetryGrid(),

            const SizedBox(height: 24),

            // 5. AI Coach Card
            if (delivery.feedback != null)
              AiCoachCard(feedback: delivery.feedback!)
            else
              _buildFallbackFeedbackCard(),

            const SizedBox(height: 32),

            // 6. Action Buttons
            _buildBottomActionButtons(context),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildClassificationRow() {
    final lengthColor = _getLengthColor(delivery.lengthClassification);

    return Row(
      children: [
        // Length Tag
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: lengthColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: lengthColor.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LENGTH',
                  style: TextStyle(
                    color: CrickSenseColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  delivery.formattedLength,
                  style: TextStyle(
                    color: lengthColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 12),

        // Line Tag
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: CrickSenseColors.zoneFull.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CrickSenseColors.zoneFull.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LINE',
                  style: TextStyle(
                    color: CrickSenseColors.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  delivery.formattedLine,
                  style: const TextStyle(
                    color: CrickSenseColors.zoneFull,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPitchSectionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '2D PITCH LANDING ZONE',
              style: TextStyle(
                color: CrickSenseColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'ICC Standard 22-Yard Dimension Mapping',
              style: TextStyle(
                color: CrickSenseColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: CrickSenseColors.surfaceElevated,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: CrickSenseColors.border),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.touch_app, size: 12, color: CrickSenseColors.primaryGreen),
              SizedBox(width: 4),
              Text(
                'Interactive',
                style: TextStyle(
                  color: CrickSenseColors.primaryGreen,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTelemetryGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PRECISION TELEMETRY',
          style: TextStyle(
            color: CrickSenseColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: 'DISTANCE FROM WICKETS',
                value: '${delivery.pitchY.toStringAsFixed(2)} m',
                subtitle: 'Longitudinal pitch landing',
                icon: Icons.straighten,
                accentColor: CrickSenseColors.primaryGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                title: 'LATERAL DEVIATION',
                value: '${delivery.pitchX.abs().toStringAsFixed(2)} m',
                subtitle: delivery.pitchX > 0 ? 'Outside Off Stump' : 'Down Leg Side',
                icon: Icons.swap_horiz,
                accentColor: CrickSenseColors.speedGold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMetricTile(
                title: 'PEAK VELOCITY',
                value: '${delivery.releaseSpeedKph.toStringAsFixed(1)} km/h',
                subtitle: '${delivery.releaseSpeedMph.toStringAsFixed(1)} mph at release',
                icon: Icons.speed,
                accentColor: CrickSenseColors.zoneFull,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricTile(
                title: 'POST-BOUNCE SEAM',
                value: '${delivery.swingDeviationDeg >= 0 ? '+' : ''}${delivery.swingDeviationDeg.toStringAsFixed(1)}°',
                subtitle: delivery.swingDeviationDeg > 0 ? 'Natural deviation away' : 'Inward cutter / seam',
                icon: Icons.navigation_outlined,
                accentColor: CrickSenseColors.zoneYorker,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricTile({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CrickSenseColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CrickSenseColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: CrickSenseColors.textSecondary,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: CrickSenseColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: CrickSenseColors.textSecondary,
              fontSize: 11,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackFeedbackCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CrickSenseColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CrickSenseColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🤖 AI COACH INSIGHT',
            style: TextStyle(
              color: CrickSenseColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Solid bowling delivery. Focus on repeating your release point and upright seam presentation.',
            style: TextStyle(
              color: CrickSenseColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => CameraScreen(sessionId: delivery.sessionId),
                ),
              );
            },
            icon: const Icon(Icons.videocam_outlined, size: 20),
            label: const Text('Record Next Delivery'),
            style: ElevatedButton.styleFrom(
              backgroundColor: CrickSenseColors.primaryGreen,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.dashboard_outlined, size: 18),
            label: const Text('Back to Dashboard'),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color _getLengthColor(String classification) {
    final lower = classification.toLowerCase();
    if (lower.contains('yorker')) return CrickSenseColors.zoneYorker;
    if (lower.contains('full')) return CrickSenseColors.zoneFull;
    if (lower.contains('short')) return CrickSenseColors.zoneShort;
    if (lower.contains('bouncer')) return CrickSenseColors.zoneBouncer;
    return CrickSenseColors.zoneGoodLength;
  }
}
