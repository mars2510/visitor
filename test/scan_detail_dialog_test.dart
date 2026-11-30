import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/models/visitor_model.dart';
import 'package:visitor_tracker/widgets/scan_detail_dialog.dart';

void main() {
  testWidgets('destination scan shows validation without status action choices', (
    tester,
  ) async {
    final visitor = VisitorModel.fromJson({
      'id': 1,
      'nama': 'Pengunjung',
      'status_kunjungan': 'Supplier',
      'status': 'dalam tujuan',
      'barcode': 'BC-1',
      'waktu_masuk': '2026-01-02T10:00:00',
      'destinations': [
        {
          'id': 10,
          'pos_id': 3,
          'pos': 'POS 2',
          'status': 'dalam tujuan',
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => ScanDetailDialog.show(
              context,
              visitor,
              'security',
              '3',
              destination: visitor.destinations.first,
              onSuccess: () {},
            ),
            child: const Text('Scan'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();

    expect(find.text('Validasi Pos Tujuan'), findsOneWidget);
    expect(find.text('Masuk Pos'), findsNothing);
    expect(find.text('Selesai di Pos'), findsNothing);
    expect(
      find.text('Barcode berhasil divalidasi. Status kunjungan telah diperbarui.'),
      findsOneWidget,
    );
  });
}
