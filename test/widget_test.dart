import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:visitor_tracker/main.dart';

void main() {
  testWidgets('shows the login screen when no user is logged in', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const VisitorTrackerApp());
    await tester.pump();

    expect(find.text('LOGIN POS'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.data?.toLowerCase().contains('versi aplikasi') == true,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
