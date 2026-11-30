import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/models/visit_destination.dart';
import 'package:visitor_tracker/widgets/wrong_destination_dialog.dart';

void main() {
  testWidgets('shows a single destination card for one destination', (
    tester,
  ) async {
    await _openDialog(tester, const [
      VisitDestination(pos: 'POS 3 - PT Angkasa Pura'),
    ]);

    expect(find.text('Barcode'), findsOneWidget);
    expect(find.text('Nama'), findsOneWidget);
    expect(find.text('POS 3 - PT Angkasa Pura'), findsOneWidget);
    expect(find.text('POS 5 - PT Buana Lestari'), findsNothing);
  });

  testWidgets('shows a separate card for each of multiple destinations', (
    tester,
  ) async {
    await _openDialog(tester, const [
      VisitDestination(pos: 'POS 3 - PT Angkasa Pura'),
      VisitDestination(pos: 'POS 5 - PT Buana Lestari'),
    ]);

    expect(find.text('POS 3 - PT Angkasa Pura'), findsOneWidget);
    expect(find.text('POS 5 - PT Buana Lestari'), findsOneWidget);
  });

  testWidgets('shows only parsed destination names from server message', (
    tester,
  ) async {
    await _openDialog(
      tester,
      const [],
      serverMessage:
          'Pos tujuan tidak sesuai. Pengunjung harus menuju: '
          'POS 3 - PT Angkasa Pura, POS 5 - PT Buana Lestari',
    );

    expect(find.text('Anggara'), findsOneWidget);
    expect(find.text('POS 3 - PT Angkasa Pura'), findsOneWidget);
    expect(find.text('POS 5 - PT Buana Lestari'), findsOneWidget);
    expect(find.textContaining('Pengunjung harus menuju'), findsNothing);
  });
}

Future<void> _openDialog(
  WidgetTester tester,
  List<VisitDestination> destinations, {
  String? serverMessage,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showWrongDestinationDialog(
              context,
              destinations: destinations,
              visitorName: 'Anggara',
              barcode: 'ADR-39C3P6',
              serverMessage: serverMessage,
            ),
            child: const Text('Show'),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('Show'));
  await tester.pumpAndSettle();
}
