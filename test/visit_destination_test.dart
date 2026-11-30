import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/models/visit_destination.dart';
import 'package:visitor_tracker/models/visitor_model.dart';
import 'package:visitor_tracker/services/visitor_notification_tracker.dart';

void main() {
  group('VisitDestination', () {
    test('parses destination IDs and independent progress status', () {
      final destination = VisitDestination.fromJson({
        'id': 42,
        'pos_id': 9,
        'pos_code': 'P9',
        'pos': 'POS 9',
        'status': 'dalam tujuan',
      });

      expect(destination.id, 42);
      expect(destination.posId, 9);
      expect(destination.isInDestination, isTrue);
      expect(destination.isWaiting, isFalse);
      expect(destination.matchesPos('9', 'POS 9'), isTrue);
      expect(destination.matchesPos('P9', 'POS 9'), isTrue);
    });

    test('matches position code and completion aliases', () {
      final destination = VisitDestination.fromJson({
        'id': '5',
        'pos_code': 'B',
        'pos': 'POS 2',
        'status': 'completed',
      });

      expect(destination.matchesPos('B', 'PT B'), isTrue);
      expect(destination.isComplete, isTrue);
    });
  });

  test('VisitorModel retains multiple destination statuses in JSON', () {
    final visitor = VisitorModel.fromJson({
      'id': 10,
      'nama': 'Pengunjung',
      'status_kunjungan': 'Supplier',
      'status': 'dalam kunjungan',
      'barcode': 'BC-10',
      'alasan_selesai': 'Pihak yang dituju tidak berada di tempat',
      'waktu_masuk': '2026-01-02T10:00:00',
      'tujuan_kunjungan': [
        {'id': 1, 'pos_id': 2, 'pos': 'POS 2', 'status': 'selesai'},
        {'id': 2, 'pos_id': 9, 'pos': 'POS 9', 'status': 'menunggu'},
      ],
    });

    expect(visitor.destinations, hasLength(2));
    expect(visitor.destinations.first.isComplete, isTrue);
    expect(visitor.pendingDestinations.single.id, 2);
    expect(visitor.destinationSummary, contains('POS 2 (selesai)'));
    expect(visitor.destinationsComplete, isFalse);
    expect((visitor.toJson()['destinations'] as List), hasLength(2));
    expect(visitor.alasanSelesai, 'Pihak yang dituju tidak berada di tempat');
    expect(visitor.toJson()['alasan_selesai'], visitor.alasanSelesai);
  });

  test('next destination follows registration order', () {
    final visitor = VisitorModel.fromJson({
      'id': 14,
      'nama': 'Pengunjung',
      'status_kunjungan': 'Supplier',
      'status': 'dalam kunjungan',
      'barcode': 'ADR-14',
      'waktu_masuk': '2026-01-02T10:00:00',
      'destinations': [
        {'id': 1, 'pos_id': 2, 'pos': 'POS 2', 'status': 'selesai'},
        {'id': 2, 'pos_id': 9, 'pos': 'POS 9', 'status': 'menunggu'},
        {'id': 3, 'pos_id': 3, 'pos': 'POS 3', 'status': 'menunggu'},
      ],
    });

    expect(visitor.nextDestination?.pos, 'POS 9');
  });

  test('legacy route data cannot authorize checkout without progress', () {
    final visitor = VisitorModel.fromJson({
      'id': 11,
      'nama': 'Pengunjung',
      'status_kunjungan': 'Supplier',
      'status': 'dalam kunjungan',
      'barcode': 'BC-11',
      'waktu_masuk': '2026-01-02T10:00:00',
      'tujuan': ['POS 2', 'POS 9'],
    });

    expect(visitor.destinationsComplete, isFalse);
  });

  test(
    'visitor notification tracker alerts only for newly matching visitors',
    () {
      final tracker = VisitorNotificationTracker();
      final mainVisitor = VisitorModel.fromJson({
        'id': 12,
        'nama': 'Pengunjung Baru',
        'status': 'masuk',
        'barcode': 'BC-12',
        'waktu_masuk': '2026-01-02T10:00:00',
      });

      expect(
        tracker.findNewVisitors(
          visitors: [mainVisitor],
          userRole: 'utama',
          userPos: '1',
          posName: 'POS 1 - Utama',
        ),
        isEmpty,
      );
      expect(
        tracker.findNewVisitors(
          visitors: [mainVisitor],
          userRole: 'utama',
          userPos: '1',
          posName: 'POS 1 - Utama',
        ),
        isEmpty,
      );

      final nextVisitor = VisitorModel.fromJson({
        'id': 13,
        'nama': 'Pengunjung Berikutnya',
        'status': 'masuk',
        'barcode': 'BC-13',
        'waktu_masuk': '2026-01-02T10:05:00',
      });
      expect(
        tracker
            .findNewVisitors(
              visitors: [mainVisitor, nextVisitor],
              userRole: 'utama',
              userPos: '1',
              posName: 'POS 1 - Utama',
            )
            .map((visitor) => visitor.id),
        [13],
      );
    },
  );
}
