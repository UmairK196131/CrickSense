import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/ai_feedback.dart';

class AiCoachCard extends StatelessWidget {
  final AiFeedback feedback;

  const AiCoachCard({
    super.key,
    required this.feedback,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CrickSenseColors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: CrickSenseColors.primaryGreen.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: CrickSenseColors.primaryGreen.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: CrickSenseColors.primaryGreen.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Text('🤖', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI COACH INSIGHT',
                      style: TextStyle(
                        color: CrickSenseColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      'Automated Technique & Strategy Analysis',
                      style: TextStyle(
                        color: CrickSenseColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: CrickSenseColors.primaryGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: CrickSenseColors.primaryGreen.withValues(alpha: 0.5),
                  ),
                ),
                child: const Text(
                  'PRO AI',
                  style: TextStyle(
                    color: CrickSenseColors.primaryGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Main Observation / Coaching Tip
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CrickSenseColors.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CrickSenseColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.format_quote_rounded,
                  color: CrickSenseColors.primaryGreen,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    feedback.coachingTip,
                    style: const TextStyle(
                      color: CrickSenseColors.textPrimary,
                      fontSize: 14,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Detected Flaw Section (if present)
          if (feedback.flawDetected != null && feedback.flawDetected!.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CrickSenseColors.cricketRed.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CrickSenseColors.cricketRed.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: CrickSenseColors.cricketRed,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TECHNIQUE FLAW DETECTED',
                          style: TextStyle(
                            color: CrickSenseColors.cricketRed,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          feedback.flawDetected!,
                          style: const TextStyle(
                            color: CrickSenseColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Recommended Drill Section
          if (feedback.drillRecommendation.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CrickSenseColors.zoneFull.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CrickSenseColors.zoneFull.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.fitness_center_rounded,
                    color: CrickSenseColors.zoneFull,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'RECOMMENDED DRILL',
                          style: TextStyle(
                            color: CrickSenseColors.zoneFull,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          feedback.drillRecommendation,
                          style: const TextStyle(
                            color: CrickSenseColors.textPrimary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Rule Findings / Criteria Tags
          if (feedback.ruleFindings.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: feedback.ruleFindings.map((finding) {
                final formatted = finding.replaceAll('_', ' ').toUpperCase();
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: CrickSenseColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: CrickSenseColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 13,
                        color: CrickSenseColors.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        formatted,
                        style: const TextStyle(
                          color: CrickSenseColors.textSecondary,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
