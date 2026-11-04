import 'package:flutter_test/flutter_test.dart';
import 'package:cricksense/main.dart';

void main() {
  testWidgets('CrickSenseApp smoke test renders home dashboard', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const CrickSenseApp());

    // Advance timer past the async mock loading delay (300ms)
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Verify CrickSense title and key elements
    expect(find.text('CrickSense'), findsOneWidget);
    expect(find.text('Record Delivery'), findsWidgets);
    expect(find.text('Muhammad Umair'), findsOneWidget);
    expect(find.text('TOTAL BALLS'), findsOneWidget);
  });
}
