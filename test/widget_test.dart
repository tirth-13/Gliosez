import 'package:flutter_test/flutter_test.dart';
import 'package:gliosez/app/app.dart';

void main() {
  testWidgets('Gliosez dashboard renders correctly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const GliosezApp());

    expect(find.text('Gliosez'), findsOneWidget);
    expect(find.text('Development overview'), findsOneWidget);
    expect(find.text('Project overview'), findsOneWidget);
    expect(find.text('Current milestone'), findsOneWidget);
    expect(find.text('Application foundation'), findsOneWidget);
    expect(find.text('Build. Learn. Evolve.'), findsOneWidget);
  });
}
