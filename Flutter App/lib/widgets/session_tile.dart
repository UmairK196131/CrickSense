import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/bowling_session.dart';
import '../theme/app_colors.dart';
import 'common.dart';

class SessionTile extends StatelessWidget {
  const SessionTile({super.key, required this.session, required this.onTap, this.onLongPress});

  final BowlingSession session;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final s = session;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onLongPress: onLongPress,
        child: AppCard(
          onTap: onTap,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(s.sessionName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  ),
                  Tag(s.isActive ? 'Active' : 'Completed', color: s.isActive ? AppColors.amber : AppColors.green),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${Fmt.dateTime(s.startTime)}${s.location == null ? '' : ' · ${s.location}'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Metric('Balls', '${s.totalDeliveries}'),
                  _Metric('Avg km/h', Fmt.number(s.averageSpeed)),
                  _Metric('Best km/h', Fmt.number(s.bestSpeed)),
                  _Metric('Accuracy', Fmt.percent(s.accuracy)),
                  _Metric('Consist.', s.consistencyScore == null ? 'N/A' : Fmt.number(s.consistencyScore)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
