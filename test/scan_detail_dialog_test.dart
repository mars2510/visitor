import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/models/visitor_model.dart';
import 'package:visitor_tracker/widgets/scan_detail_dialog.dart';
import 'package:visitor_tracker/widgets/visitor_detail_dialog.dart';

void main() {
  testWidgets(
    'destination scan shows validation without status action choices',
    (tester) async {
      final visitor = VisitorModel.fromJson({
        'id': 1,
        'nama': 'Pengunjung',
        'status_kunjungan': 'Supplier',
        'status': 'dalam tujuan',
        'barcode': 'BC-1',
        'waktu_masuk': '2026-01-02T10:00:00',
        'destinations': [
          {'id': 10, 'pos_id': 3, 'pos': 'POS 2', 'status': 'dalam tujuan'},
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
        find.text(
          'Barcode berhasil divalidasi. Status kunjungan telah diperbarui.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('anomalous visitor shows warning and requires entry note', (
    tester,
  ) async {
    final visitor = VisitorModel.fromJson({
      'id': 2,
      'nama': 'Pengunjung Anomali',
      'status_kunjungan': 'Supplier',
      'status': 'masuk',
      'barcode': 'BC-2',
      'waktu_masuk': '2026-12-02T10:00:00',
      'anomali': {
        'bulan': '2026-11',
        'alasan': 'Durasi kunjungan terlalu lama',
        'status_teguran': 'Belum ditegur',
        'skor': 0.62,
      },
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => ScanDetailDialog.show(
              context,
              visitor,
              'utama',
              '2',
              onSuccess: () {},
            ),
            child: const Text('Scan'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();

    expect(find.text('ANOMALI'), findsOneWidget);
    expect(find.text('Durasi kunjungan terlalu lama'), findsOneWidget);
    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();

    expect(find.text('Pengunjung Anomali'), findsWidgets);
    expect(find.text('Catatan teguran dan arahan security'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan security wajib diisi'), findsOneWidget);

    await tester.tap(find.text('Tutup').last);
    await tester.pumpAndSettle();
    expect(find.text('ANOMALI'), findsOneWidget);
  });

  testWidgets('home detail also shows anomaly warning and entry prompt', (
    tester,
  ) async {
    final visitor = VisitorModel.fromJson({
      'id': 3,
      'nama': 'Pengunjung Home',
      'status_kunjungan': 'Supplier',
      'status': 'masuk',
      'barcode': 'BC-3',
      'waktu_masuk': '2026-12-02T10:00:00',
    });
    const anomaly = VisitorAnomaly(
      month: '2026-11',
      reason: 'Frekuensi kunjungan cukup tinggi',
      reviewStatus: 'Belum ditegur',
      score: 0.61,
      securityNote: '',
      securityBy: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => VisitorDetailDialog.show(
              context,
              visitor,
              'utama',
              '2',
              anomaly: anomaly,
              onSuccess: () {},
            ),
            child: const Text('Open Home Detail'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Home Detail'));
    await tester.pumpAndSettle();
    expect(find.text('ANOMALI'), findsOneWidget);
    expect(find.text('Frekuensi kunjungan cukup tinggi'), findsOneWidget);

    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan teguran dan arahan security'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
