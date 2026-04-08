import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_lift/main.dart';

void main() {
  testWidgets('Welcome screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const LectureLift());

    // Verify that the welcome screen text is present.
    expect(find.text('LectureLift'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
