import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../models/session.dart';

class SessionCard extends StatelessWidget {
  final BowlingSession session;
  final bool isSelected;
  final VoidCallback onTap;

  const SessionCard({
    super.key,
    required this.session,
    this.isSelected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM d, yyyy • h:mm a');
    final formattedDate = dateFormat.format(session.date);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? CrickSenseColors.surfaceElevated
              : CrickSenseColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? CrickSenseColors.primaryGreen
                : CrickSenseColors.border,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Title + Pitch Tag
            Row(
              children: [
                Expanded(
                  child: Text(
                    session.title,
                    style: const TextStyle(
                      color: CrickSenseColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: CrickSenseColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: CrickSenseColors.border),
                  ),
                  child: Text(
                    session.pitchType.toUpperCase(),
                    style: const TextStyle(
                      color: CrickSenseColors.textSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              formattedDate,
              style: const TextStyle(
                color: CrickSenseColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            // Metrics Row
            Row(
              children: [
                _MiniMetric(
                  label: 'Deliveries',
                  value: '${session.totalDeliveries}',
                  color: CrickSenseColors.textPrimary,
                ),
                const SizedBox(width: 16),
                _MiniMetric(
                  label: 'Avg Speed',
                  value: session.avgSpeedKph > 0
                      ? '${session.avgSpeedKph} km/h'
                      : '--',
                  color: CrickSenseColors.speedGold,
                ),
                const SizedBox(width: 16),
                _MiniMetric(
                  label: 'Consistency',
                  value: session.consistencyScore > 0
                      ? '${session.consistencyScore.toInt()}%'
                      : '--',
                  color: CrickSenseColors.primaryGreen,
                ),
                const Spacer(),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: CrickSenseColors.textSecondary,
                  size: 14,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: CrickSenseColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
