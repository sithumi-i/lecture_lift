import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_lift/main.dart';

void main() {
  testWidgets('Welcome screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const LectureLift());

    expect(find.text('LectureLift'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
