import 'package:flutter_test/flutter_test.dart';
import 'package:visitor_tracker/services/api_service.dart';

void main() {
  test('uses the Railway API by default', () {
    expect(
      ApiService.baseUrl,
      'https://smart-visitor-api-production.up.railway.app/api/v1',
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
}
