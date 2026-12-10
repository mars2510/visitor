// ignore_for_file: constant_identifier_names

// ============================================================================
// FILE: constants.dart
// FUNGSI: Menyimpan semua konstanta, warna, dan helper function
// ============================================================================
//
// ⚠️ CATATAN MIGRASI KE POSTGRESQL + PYTHON:
// - File ini TIDAK PERLU DIUBAH untuk migrasi database
// - Nilai STATUS_* adalah label status mobile yang dipetakan dari status
//   PostgreSQL oleh API web.
// - Jika mengubah nilai status di sini, ubah juga di backend Python
// ============================================================================

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================================
// 1. MAPPING POS (DINAMIS)
// ============================================================================
// POS_MAP sekarang bisa di-load dari database via API
// Gunakan getPosMap() untuk mendapatkan mapping terbaru
//
// Fallback map jika belum load dari database:
const Map<String, String> POS_MAP_DEFAULT = {
  'A': 'POS 1 - Utama',
  'B': 'POS 2 - PT. Panata Jaya Mandiri',
  'C': 'POS 3 - PT. Hydraxle Perkasa',
  'D': 'POS 4 - PT. Bayung Agro Sawita',
  'E': 'POS 5 - PT. Prapat Tunggal Cipta',
  'F': 'POS 6 - PT. Selamat Sempurna Tbk',
};

// Cache untuk pos map yang di-load dari database
Map<String, String>? _cachedPosMap;

/// Mendapatkan POS_MAP (dari cache atau SharedPreferences)
/// Jika belum ada, return default map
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
      debugPrint('Error parsing pos_map: $e');
    }
  }

  return POS_MAP_DEFAULT;
}

/// Mendapatkan nama pos dari kode (synchronous, pakai cache atau default)
String getPosName(String kode) {
  if (_cachedPosMap != null) {
    return _cachedPosMap![kode] ?? kode;
  }
  return POS_MAP_DEFAULT[kode] ?? kode;
}

/// Mendapatkan label ringkas pos untuk ditampilkan pada judul halaman.
String getPosTitleLabel(String kode) {
  final posName = getPosName(kode).trim();
  final match = RegExp(
    r'^POS\s*(\d+)\b',
    caseSensitive: false,
  ).firstMatch(posName);
  if (match != null) return 'Pos ${match.group(1)}';
  return kode.isEmpty ? '' : 'Pos $kode';
}

/// Simpan pos map ke SharedPreferences (dipanggil setelah load dari API)
Future<void> savePosMap(Map<String, String> posMap) async {
  _cachedPosMap = posMap;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('pos_map', json.encode(posMap));
}

/// Clear cache pos map (dipanggil saat logout)
void clearPosMapCache() {
  _cachedPosMap = null;
}

// Untuk backward compatibility - pakai default map
// ignore: non_constant_identifier_names
Map<String, String> get POS_MAP => _cachedPosMap ?? POS_MAP_DEFAULT;

// ============================================================================
// 2. WARNA UTAMA APLIKASI
// ============================================================================
// Ubah warna ini untuk mengubah tema aplikasi secara global
const primaryColor = Color(0xFF2196F3); // Biru terang (Material Blue 500)

// ============================================================================
// 3. KONSTANTA STATUS PENGUNJUNG
// ============================================================================
// Status yang digunakan UI mobile; API web memetakannya dari status PostgreSQL.
//
// ⚠️ PENTING: Jika mengubah nilai di sini, pastikan juga mengubah di:
//    - Backend Python (saat migrasi)
//    - Database PostgreSQL
const String STATUS_MASUK = 'masuk'; // Baru daftar, belum divalidasi
const String STATUS_DALAM_KUNJUNGAN =
    'dalam kunjungan'; // Diterima pos utama (hijau)
const String STATUS_DATA_DITOLAK = 'data ditolak'; // Ditolak pos utama (merah)
const String STATUS_DALAM_TUJUAN =
    'dalam tujuan'; // Diterima pos tujuan (kuning)
const String STATUS_TUJUAN_DITOLAK =
    'tujuan ditolak'; // Status lama, dipertahankan untuk membaca data historis
const String STATUS_SELESAI = 'selesai'; // Sudah checkout (putih)

// ============================================================================
// 4. KONSTANTA ACTION UNTUK API
// ============================================================================
// Nilai-nilai ini dikirim ke backend saat update status.
//
// ⚠️ CATATAN MIGRASI: Sesuaikan dengan endpoint Python nanti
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

// ============================================================================
// 5. HELPER FUNCTIONS
// ============================================================================

/// Mengubah teks menjadi Capitalize Each Word
/// Contoh: "dalam kunjungan" → "Dalam Kunjungan"
String capitalizeEachWord(String text) {
  if (text.isEmpty) return text;
  return text
      .split(' ')
      .map((word) {
        if (word.isEmpty) return word;
        return word[0].toUpperCase() + word.substring(1).toLowerCase();
      })
      .join(' ');
}

/// Mendapatkan label status untuk ditampilkan (dengan Capitalize)
String getStatusLabel(String status) {
  return capitalizeEachWord(status);
}

// ============================================================================
// 6. HELPER WIDGET
// ============================================================================

/// Widget untuk menampilkan baris informasi dengan format yang rapih
/// Label dan value dipisahkan dengan titik dua yang sejajar
///
/// Contoh penggunaan:
/// buildInfoRow('Nama', 'John Doe')
/// buildInfoRow('Nama', 'John Doe', isBold: true) // untuk teks tebal & lebih besar
///
/// Hasil:
/// Nama       : John Doe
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
