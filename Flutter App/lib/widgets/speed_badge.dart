import 'package:flutter/material.dart';
import '../core/theme.dart';

enum PaceTier {
  expressFast('EXPRESS FAST', CrickSenseColors.cricketRed, Icons.bolt),
  fastMedium('FAST-MEDIUM', CrickSenseColors.speedGold, Icons.speed),
  mediumPace('MEDIUM PACE', CrickSenseColors.zoneFull, Icons.trending_up),
  spinOrSlow('SPIN / SLOW', CrickSenseColors.zoneYorker, Icons.rotate_right);

  final String label;
  final Color color;
  final IconData icon;

  const PaceTier(this.label, this.color, this.icon);

  static PaceTier fromKph(double kph) {
    if (kph >= 135.0) return PaceTier.expressFast;
    if (kph >= 120.0) return PaceTier.fastMedium;
    if (kph >= 100.0) return PaceTier.mediumPace;
    return PaceTier.spinOrSlow;
  }
}

class SpeedBadge extends StatelessWidget {
  final double speedKph;
  final double speedMph;
  final double? swingDeviationDeg;
  final bool compact;

  const SpeedBadge({
    super.key,
    required this.speedKph,
    required this.speedMph,
    this.swingDeviationDeg,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final tier = PaceTier.fromKph(speedKph);

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: tier.color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: tier.color.withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tier.icon, size: 14, color: tier.color),
            const SizedBox(width: 6),
            Text(
              '${speedKph.toStringAsFixed(1)} km/h',
              style: TextStyle(
                color: tier.color,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CrickSenseColors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: CrickSenseColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: tier.color.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Title + Pace Tier Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: tier.color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(tier.icon, size: 16, color: tier.color),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'RELEASE SPEED',
                    style: TextStyle(
                      color: CrickSenseColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tier.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tier.color.withValues(alpha: 0.5)),
                ),
                child: Text(
                  tier.label,
                  style: TextStyle(
                    color: tier.color,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Speed Values Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                speedKph.toStringAsFixed(1),
                style: const TextStyle(
                  color: CrickSenseColors.textPrimary,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                  letterSpacing: -1.0,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'KM/H',
                style: TextStyle(
                  color: CrickSenseColors.speedGold,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(width: 14),
              Text(
                '•  ${speedMph.toStringAsFixed(1)} mph',
                style: const TextStyle(
                  color: CrickSenseColors.textSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          if (swingDeviationDeg != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: CrickSenseColors.surfaceElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: CrickSenseColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    swingDeviationDeg! > 0
                        ? Icons.turn_right_rounded
                        : swingDeviationDeg! < 0
                            ? Icons.turn_left_rounded
                            : Icons.straight_rounded,
                    size: 16,
                    color: CrickSenseColors.primaryGreen,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatSwing(swingDeviationDeg!),
                    style: const TextStyle(
                      color: CrickSenseColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatSwing(double deg) {
    if (deg.abs() < 0.2) return 'Straight Delivery (0.0° Deviation)';
    final direction = deg > 0 ? 'Seam Away / Outswing' : 'Seam In / Inswing';
    return '${deg.abs().toStringAsFixed(1)}° $direction';
  }
}
