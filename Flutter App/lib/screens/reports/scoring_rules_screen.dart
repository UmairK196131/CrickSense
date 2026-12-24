import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/report_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/common.dart';

/// Explains every formula, using the weights returned by the backend
/// (so the explanation always matches the real calculation).
class ScoringRulesScreen extends StatelessWidget {
  const ScoringRulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.read<ReportService>();
    return Scaffold(
      appBar: AppBar(title: const Text('How scores are calculated')),
      body: AsyncView<Map<String, dynamic>>(
        load: service.scoringRules,
        builder: (context, rules, _) {
          final quality = rules['quality'] as Map<String, dynamic>;
          final threat = rules['wicket_threat'] as Map<String, dynamic>;
          return ListView(padding: const EdgeInsets.all(16), children: [
            const AppCard(
              highlight: true,
              child: Text(
                'CrickSense uses only the values you enter and fixed mathematical rules. There is no AI, machine learning or automatic ball tracking. '
                'Consistency, Delivery Quality and Wicket Threat are project-defined indicators, not official cricket standards.',
                style: TextStyle(color: AppColors.textPrimary),
              ),
            ),
            _Rule('Bowling speed', rules['speed'] as String),
            _Rule('Average speed', rules['average_speed'] as String),
            _Rule('Best speed', rules['best_speed'] as String),
            _Rule('Accuracy', rules['accuracy'] as String),
            _Rule('Consistency score', rules['consistency'] as String),
            _WeightedRule(title: 'Delivery Quality Score', data: quality),
            _WeightedRule(title: 'Wicket Threat Score', data: threat),
            _Rule('Missing outcome', rules['missing_outcome'] as String),
          ]);
        },
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule(this.title, this.text);

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.green)),
            const SizedBox(height: 6),
            Text(text, style: const TextStyle(color: AppColors.textPrimary)),
          ]),
        ),
      );
}

class _WeightedRule extends StatelessWidget {
  const _WeightedRule({required this.title, required this.data});

  final String title;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final weights = (data['weights'] as Map<String, dynamic>);
    final tables = data.entries.where((e) => e.key.endsWith('_values')).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.green)),
          const SizedBox(height: 6),
          Text(data['formula'] as String, style: const TextStyle(color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          Text('Weights: ${weights.entries.map((e) => '${e.key} ${e.value}').join(', ')} (total 100)'),
          for (final t in tables) ...[
            const SizedBox(height: 12),
            Text(t.key.replaceAll('_values', '').toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
            for (final e in (t.value as Map<String, dynamic>).entries) InfoRow(e.key, (e.value as num).toStringAsFixed(2)),
          ],
          if (data['note'] != null) ...[const SizedBox(height: 8), Text(data['note'] as String, style: const TextStyle(color: AppColors.amber))],
        ]),
      ),
    );
  }
}
