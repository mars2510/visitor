import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:visitor_tracker/main.dart';

void main() {
  testWidgets('shows the login screen when no user is logged in', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const VisitorTrackerApp());
    await tester.pump();

    expect(find.text('LOGIN POS'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });
}
