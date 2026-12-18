import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/models/visitor_model.dart';
import 'package:visitor_tracker/services/api_service.dart';

void main() {
  test('uses the Azure API by default', () {
    expect(
      ApiService.baseUrl,
      'https://smartvisitor-a7ezhgamgqe4g5gd.indonesiacentral-01.azurewebsites.net/api/v1',
    );
  });

  test('adds the API path to a server root URL', () {
    expect(
      ApiService.normalizeBaseUrl('http://192.168.1.10:8000/'),
      'http://192.168.1.10:8000/api/v1',
    );
  });

  test('preserves a URL already ending in the API path', () {
    expect(
      ApiService.normalizeBaseUrl('https://example.com/api/v1/'),
      'https://example.com/api/v1',
    );
  });

  test('rejects server URLs with unsupported paths', () {
    expect(
      () => ApiService.normalizeBaseUrl('https://example.com/admin'),
      throwsFormatException,
    );
  });

  test('reads anomaly data from supported response envelopes', () {
    final anomaly = {
      'month': '2026-11',
      'reason': 'Kunjungan terlalu lama',
      'review_status': 'Menunggu persetujuan',
      'score': 0.62,
    };

    expect(ApiService.parseVisitorAnomalyResponse({'data': anomaly}), anomaly);
    expect(
      ApiService.parseVisitorAnomalyResponse({'anomaly': anomaly}),
      anomaly,
    );
    expect(ApiService.parseVisitorAnomalyResponse(anomaly), anomaly);
    expect(
      ApiService.parseVisitorAnomalyResponse({
        'data': {'anomaly': anomaly},
      }),
      anomaly,
    );

    final parsed = VisitorAnomaly.fromJson(anomaly);
    expect(parsed.month, '2026-11');
    expect(parsed.reason, 'Kunjungan terlalu lama');
    expect(parsed.reviewStatus, 'Menunggu persetujuan');

    final visitor = VisitorModel.fromJson({
      'id': 1,
      'nama': 'Pengunjung',
      'status_kunjungan': 'Supplier',
      'status': 'masuk',
      'barcode': 'BC-1',
      'waktu_masuk': '2026-12-10T10:00:00',
      'anomaly': anomaly,
    });
    expect(visitor.anomaly?.month, '2026-11');
  });

  test('returns null when the response has no anomaly', () {
    expect(ApiService.parseVisitorAnomalyResponse({'data': null}), isNull);
  });

  test('preserves a positive anomaly flag without details', () {
    expect(ApiService.parseVisitorAnomalyResponse({'is_anomaly': true}), {
      'is_anomaly': true,
    });
  });

  test('rejects an invalid anomaly response shape', () {
    expect(
      () => ApiService.parseVisitorAnomalyResponse({'data': 'invalid'}),
      throwsFormatException,
    );
  });

  test('rejects responses with no recognized anomaly fields', () {
    expect(
      () => ApiService.parseVisitorAnomalyResponse({
        'status': 'success',
        'message': 'ok',
      }),
      throwsFormatException,
    );
  });
}
