import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _productionBaseUrl =
      'https://smartvisitor-a7ezhgamgqe4g5gd.indonesiacentral-01.azurewebsites.net/api/v1';
  static final String _baseUrl = normalizeBaseUrl(
    _configuredBaseUrl.isNotEmpty ? _configuredBaseUrl : _productionBaseUrl,
  );

  static String get baseUrl => _baseUrl;

  static String normalizeBaseUrl(String url) {
    final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'URL harus berupa alamat HTTP/HTTPS yang valid.',
      );
    }

    if (uri.path.isEmpty) return '$trimmed/api/v1';
    if (uri.path.endsWith('/api/v1')) return trimmed;
    throw const FormatException('URL harus diakhiri dengan /api/v1.');
  }

  static Future<Map<String, String>> _headers({
    bool authenticated = true,
  }) async {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authenticated) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('access_token');
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  static Map<String, dynamic> _decode(http.Response response) {
    final decoded = json.decode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw const FormatException('Format response API tidak valid');
  }

  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {'username': username, 'password': password},
    );
    if (response.statusCode != 200) {
      final decoded = _decode(response);
      return {
        'status': 'error',
        'message': decoded['detail'] ?? 'Username atau password salah',
      };
    }
    return _decode(response);
  }

  static Future<Map<String, dynamic>> getCurrentUser(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/auth/me'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );
    if (response.statusCode != 200) {
      final decoded = _decode(response);
      throw http.ClientException(
        (decoded['detail'] ?? 'Sesi login tidak valid').toString(),
      );
    }
    return _decode(response);
  }

  static Future<bool> testConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/mobile/pos'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (error) {
      debugPrint('Koneksi API gagal: $error');
      return false;
    }
  }

  static Future<Map<String, dynamic>> getVisitor(String barcode) async {
    final response = await http.post(
      Uri.parse('$baseUrl/mobile/scans'),
      headers: await _headers(),
      body: json.encode({'barcode': barcode}),
    );
    final decoded = _decode(response);
    if (response.statusCode == 200) return decoded;
    return {
      'status': 'error',
      'message': decoded['detail'] ?? 'Gagal memvalidasi barcode',
    };
  }

  static Future<Map<String, dynamic>?> getVisitorAnomaly(String barcode) async {
    final response = await http.get(
      Uri.parse('$baseUrl/mobile/anomalies/${Uri.encodeComponent(barcode)}'),
      headers: await _headers(),
    );
    final decoded = _decode(response);
    if (response.statusCode != 200) {
      throw http.ClientException(
        (decoded['detail'] ?? 'Gagal memeriksa status anomali').toString(),
      );
    }
    return parseVisitorAnomalyResponse(decoded);
  }

  static Map<String, dynamic>? parseVisitorAnomalyResponse(
    Map<String, dynamic> response,
  ) {
    final anomaly =
        response['data'] ?? response['anomali'] ?? response['anomaly'];
    if (anomaly == null) {
      const anomalyFields = [
        'bulan',
        'month',
        'alasan',
        'reason',
        'anomaly_month',
        'anomaly_reason',
      ];
      if (anomalyFields.any(response.containsKey) ||
          response['is_anomaly'] == true ||
          response['anomaly_detected'] == true) {
        return response;
      }
      if (response.containsKey('data') ||
          response.containsKey('anomali') ||
          response.containsKey('anomaly') ||
          response.containsKey('is_anomaly') ||
          response.containsKey('anomaly_detected')) {
        return null;
      }
      throw const FormatException('Format status anomali tidak valid');
    }

    if (anomaly is! Map) {
      throw const FormatException('Format status anomali tidak valid');
    }

    final nestedAnomaly = anomaly['anomali'] ?? anomaly['anomaly'];
    if (nestedAnomaly == null &&
        (anomaly.containsKey('anomali') || anomaly.containsKey('anomaly'))) {
      return null;
    }
    if (nestedAnomaly is Map) {
      return Map<String, dynamic>.from(nestedAnomaly);
    }
    return Map<String, dynamic>.from(anomaly);
  }

  static Future<List<dynamic>> getTodayVisitors() async {
    final response = await http.get(
      Uri.parse('$baseUrl/mobile/visitors'),
      headers: await _headers(),
    );
    final decoded = _decode(response);
    if (response.statusCode == 200 && decoded['data'] is List) {
      return decoded['data'] as List<dynamic>;
    }
    throw http.ClientException(
      (decoded['detail'] ??
              decoded['message'] ??
              'Gagal memuat data pengunjung')
          .toString(),
    );
  }

  static Future<Map<String, dynamic>?> updateStatus({
    required String barcode,
    required String action,
    int? destinationId,
    String? posId,
    String? completionReason,
    String? anomalyMonth,
    String? securityNote,
  }) async {
    final body = <String, dynamic>{
      'barcode': barcode,
      'action': action,
      if (destinationId != null) 'destination_id': destinationId,
      if (posId != null) 'pos_id': posId,
      if (completionReason != null) 'alasan_selesai': completionReason.trim(),
      if (anomalyMonth != null) 'anomaly_month': anomalyMonth,
      if (securityNote != null) 'catatan_security': securityNote.trim(),
    };
    final response = await http.post(
      Uri.parse('$baseUrl/mobile/status'),
      headers: await _headers(),
      body: json.encode(body),
    );
    final decoded = _decode(response);
    if (response.statusCode == 200) return decoded;
    return {
      'status': 'error',
      'message': decoded['detail'] ?? 'Server menolak aksi',
    };
  }

  static Future<Map<String, String>?> getPosList() async {
    final response = await http.get(Uri.parse('$baseUrl/mobile/pos'));
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Gagal memuat daftar pos (${response.statusCode})',
      );
    }
    final decoded = _decode(response);
    final positions = decoded['data'];
    if (positions is! List) {
      throw const FormatException('Format daftar pos tidak valid');
    }
    final posMap = <String, String>{};
    for (final item in positions.whereType<Map>()) {
      final id = item['id']?.toString();
      final name = item['nama']?.toString();
      if (id != null && name != null && name.isNotEmpty) {
        posMap[id] = name;
      }
    }
    return posMap;
  }
}
