import 'package:cricksense/widgets/common.dart';
import 'package:cricksense/widgets/cs_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// This file exists on purpose: `flutter create` skips files that already
// exist, so it will not add its counter-app template test here.
void main() {
  testWidgets('wordmark and stat tile render', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Column(children: [
          CsLogo(),
          StatTile(label: 'Best speed', value: '129.6 km/h'),
        ]),
      ),
    ));
    expect(find.text('Best speed'), findsOneWidget);
    expect(find.text('129.6 km/h'), findsOneWidget);
  });

  testWidgets('empty state shows title and message', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: EmptyState(icon: Icons.history, title: 'No sessions yet', message: 'Start one')),
    ));
    expect(find.text('No sessions yet'), findsOneWidget);
    expect(find.text('Start one'), findsOneWidget);
  });
}
