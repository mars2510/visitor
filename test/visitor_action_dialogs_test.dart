import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/widgets/visitor_action_dialogs.dart';

void main() {
  testWidgets('checkout confirmation returns the selected result', (
    tester,
  ) async {
    bool? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              confirmed = await confirmCheckout(context);
            },
            child: const Text('Open confirmation'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open confirmation'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Apakah kamu yakin ingin menyelesaikan kunjungan dan mencatat '
        'pengunjung keluar komplek?',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Ya, Keluar'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });

  testWidgets('early completion requires a reason', (tester) async {
    String? reason;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              reason = await promptCompletionReason(context);
            },
            child: const Text('Open reason'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open reason'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Alasan wajib diisi'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField),
      'Pihak tujuan tidak ada',
    );
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(reason, 'Pihak tujuan tidak ada');
  });
}
