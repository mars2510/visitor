// ignore_for_file: constant_identifier_names

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Digunakan jika daftar pos belum tersimpan dari API.
const Map<String, String> POS_MAP_DEFAULT = {
  'A': 'POS 1 - Utama',
  'B': 'POS 2 - PT. Panata Jaya Mandiri',
  'C': 'POS 3 - PT. Hydraxle Perkasa',
  'D': 'POS 4 - PT. Bayung Agro Sawita',
  'E': 'POS 5 - PT. Prapat Tunggal Cipta',
  'F': 'POS 6 - PT. Selamat Sempurna Tbk',
};

Map<String, String>? _cachedPosMap;

/// Membaca daftar pos dari cache atau penyimpanan lokal.
Future<Map<String, String>> getPosMap() async {
  if (_cachedPosMap != null) return _cachedPosMap!;

  final prefs = await SharedPreferences.getInstance();
  final jsonStr = prefs.getString('pos_map');

  if (jsonStr != null) {
    try {
      final decoded = json.decode(jsonStr) as Map<String, dynamic>;
      _cachedPosMap = decoded.map((k, v) => MapEntry(k, v.toString()));
      return _cachedPosMap!;
    } catch (e) {
      debugPrint('Gagal membaca daftar pos tersimpan: $e');
    }
  }

  return POS_MAP_DEFAULT;
}

String getPosName(String kode) {
  if (_cachedPosMap != null) {
    return _cachedPosMap![kode] ?? kode;
  }
  return POS_MAP_DEFAULT[kode] ?? kode;
}

/// Membuat label singkat untuk nama pos di AppBar.
String getPosTitleLabel(String kode) {
  final posName = getPosName(kode).trim();
  final match = RegExp(
    r'^POS\s*(\d+)\b',
    caseSensitive: false,
  ).firstMatch(posName);
  if (match != null) return 'Pos ${match.group(1)}';
  return kode.isEmpty ? '' : 'Pos $kode';
}

const primaryColor = Color(0xFF2196F3);

// Status ini harus sesuai dengan nilai yang dikirim oleh API.
const String STATUS_MASUK = 'masuk'; // Baru daftar, belum divalidasi
const String STATUS_DALAM_KUNJUNGAN =
    'dalam kunjungan'; // Diterima pos utama (hijau)
const String STATUS_DATA_DITOLAK = 'data ditolak'; // Ditolak pos utama (merah)
const String STATUS_DALAM_TUJUAN =
    'dalam tujuan'; // Diterima pos tujuan (kuning)
const String STATUS_TUJUAN_DITOLAK = 'tujuan ditolak';
const String STATUS_SELESAI = 'selesai'; // Sudah checkout (putih)

const String ACTION_CHECKIN_MAIN = 'checkin_main'; // Terima di pos utama
const String ACTION_CHECKIN_ANOMALY_MAIN =
    'checkin_anomaly_main'; // Terima pengunjung anomali dengan catatan
const String ACTION_CHECKIN_DEST = 'checkin_dest'; // Terima di pos tujuan
const String ACTION_TOLAK_MAIN = 'tolak_main'; // Tolak di pos utama
const String ACTION_COMPLETE_DEST = 'complete_dest'; // Selesaikan tujuan aktif
const String ACTION_COMPLETE_MAIN =
    'complete_main'; // Selesaikan kunjungan lebih awal dengan alasan
const String ACTION_CHECKOUT_MAIN =
    'checkout_main'; // Checkout/selesai di pos utama

/// Membuat baris detail dengan label dan nilai.
Widget buildInfoRow(
  String label,
  String value, {
  double labelWidth = 85,
  bool isBold = false,
}) {
  final textStyle = isBold
      ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
      : const TextStyle();

  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: labelWidth,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        const Text(' : '),
        Expanded(child: Text(value, style: textStyle)),
      ],
    ),
  );
}
