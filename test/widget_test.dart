
import 'package:flutter_test/flutter_test.dart';
import 'package:gliosez/main.dart';

void main() {
  testWidgets('Gliosez application launches successfully',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GliosezApp());

    expect(find.text('Gliosez'), findsOneWidget);
    expect(find.text('Welcome to Gliosez'), findsOneWidget);
    expect(find.text('Your application starts here.'), findsOneWidget);
  });
}
