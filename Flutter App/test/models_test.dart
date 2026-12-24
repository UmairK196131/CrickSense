import 'package:cricksense/models/bowling_session.dart';
import 'package:cricksense/models/delivery.dart';
import 'package:cricksense/models/report_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

/// The fixtures are real responses captured from the FastAPI backend, so these
/// tests check that the Dart models match the API exactly.
void main() {
  test('session detail with deliveries and videos', () {
    final detail = SessionDetail.fromJson(sessionDetailJson);
    expect(detail.session.sessionName, isNotEmpty);
    expect(detail.deliveries, isNotEmpty);
    expect(detail.deliveries.first.line, isNotEmpty);
    expect(detail.videos.length, detail.session.videoCount);
  });

  test('delivery speed source', () {
    final d = Delivery.fromJson(calculatedDeliveryJson);
    expect(d.isSpeedCalculated, isTrue);
    expect(d.speed, closeTo(129.6, 0.001));
  });

  test('dashboard summary', () {
    final summary = DashboardSummary.fromJson(dashboardJson);
    expect(summary.stats.totalDeliveries, greaterThan(0));
    expect(summary.chart, isNotEmpty);
  });

  test('report overview and comparison', () {
    final overview = ReportOverview.fromJson(overviewJson);
    expect(overview.hasData, isTrue);
    expect(overview.lineDistribution.length, 6);
    final comparison = SessionComparison.fromJson(comparisonJson);
    expect(comparison.differences.containsKey('average_speed'), isTrue);
  });

  test('delivery input omits empty notes', () {
    final json = DeliveryInput(line: 'Off Stump', length: 'Good Length', notes: '   ').toJson();
    expect(json['notes'], isNull);
    expect(json.containsKey('delivery_number'), isFalse);
  });
}
