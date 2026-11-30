import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/models/visitor_model.dart';
import 'package:visitor_tracker/widgets/reenter_destination_dialog.dart';

void main() {
  testWidgets('shows reentry warning and both requested choices', (
    tester,
  ) async {
    final visitor = VisitorModel.fromJson({
      'id': 1,
      'nama': 'Anggara',
      'status_kunjungan': 'Supplier',
      'status': 'dalam kunjungan',
      'barcode': 'BC-1',
      'waktu_masuk': '2026-01-02T10:00:00',
      'destinations': [
        {'id': 10, 'pos_id': 3, 'pos': 'POS 3', 'status': 'selesai'},
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showReenterDestinationDialog(
                context,
                visitor: visitor,
                destination: visitor.destinations.first,
                userPos: '3',
              ),
              child: const Text('Scan'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Pengunjung telah selesai melakukan kunjungan di pos ini.'),
      findsOneWidget,
    );
    expect(find.text('Masuk kembali'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });
}
