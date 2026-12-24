import 'dart:typed_data';

import '../core/api_client.dart';
import '../core/formatters.dart';
import '../models/report_models.dart';

class ReportService {
  ReportService(this._api);

  final ApiClient _api;

  Future<DashboardSummary> dashboard() async => DashboardSummary.fromJson(await _api.get('/dashboard/summary') as Map<String, dynamic>);

  Future<ReportOverview> overview({DateTime? from, DateTime? to}) async => ReportOverview.fromJson(await _api.get('/reports/overview', query: {
        'date_from': from == null ? null : Fmt.apiDate(from),
        'date_to': to == null ? null : Fmt.apiDate(to),
      }) as Map<String, dynamic>);

  Future<SessionComparison> compare(int sessionA, int sessionB) async => SessionComparison.fromJson(
      await _api.get('/reports/session-comparison', query: {'session_a': sessionA, 'session_b': sessionB}) as Map<String, dynamic>);

  Future<BestDeliveries> bestDelivery() async => BestDeliveries.fromJson(await _api.get('/reports/best-delivery') as Map<String, dynamic>);

  Future<Map<String, dynamic>> scoringRules() async => await _api.get('/reports/scoring-rules') as Map<String, dynamic>;

  Future<Uint8List> overallPdf() => _api.getBytes('/reports/pdf');
}
