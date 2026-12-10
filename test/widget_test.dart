import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gliosez/app/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Gliosez displays project progress and milestones', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GliosezApp());
    await tester.pumpAndSettle();

    expect(find.text('Gliosez'), findsWidgets);
    expect(find.text('Development overview'), findsOneWidget);
    expect(find.text('Project statistics'), findsOneWidget);
    expect(find.text('Development milestones'), findsOneWidget);
    expect(find.text('Application foundation'), findsOneWidget);
    expect(find.text('Project management engine'), findsOneWidget);
    expect(find.text('Data persistence'), findsOneWidget);
  });
}
