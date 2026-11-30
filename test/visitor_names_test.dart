import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/models/visitor_model.dart';
import 'package:visitor_tracker/widgets/visitor_card_home.dart';
import 'package:visitor_tracker/widgets/visitor_name_info.dart';

void main() {
  final visitor = VisitorModel.fromJson({
    'id': 1,
    'nama': 'Nama Utama',
    'nama_lainnya': 'Nama Kedua, Nama Ketiga',
    'status_kunjungan': 'Supplier',
    'status': 'masuk',
    'barcode': 'BC-1',
    'waktu_masuk': '2026-01-02T10:00:00',
    'jumlah_pengunjung': 3,
  });

  test('uses the registered visitor as the primary display name', () {
    expect(visitor.displayName, 'Nama Utama');
    expect(visitor.additionalVisitorNames, ['Nama Kedua', 'Nama Ketiga']);
  });

  testWidgets('card only shows the primary visitor name', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisitorCardHome(visitor: visitor, onTap: () {}),
        ),
      ),
    );

    expect(find.text('Nama Utama'), findsOneWidget);
    expect(find.text('Nama Kedua'), findsNothing);
    expect(find.text('Nama Ketiga'), findsNothing);
  });

  testWidgets('popup name details show primary and additional visitors', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: buildVisitorNameInfo(visitor))),
    );

    expect(find.text('Nama Utama'), findsOneWidget);
    expect(find.text('Nama Kedua\nNama Ketiga'), findsOneWidget);
  });
}
