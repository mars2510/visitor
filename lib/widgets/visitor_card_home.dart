/// =============================================================================
/// VISITOR_CARD_HOME.DART - Widget Card untuk Menampilkan Data Pengunjung
/// =============================================================================
///
/// FUNGSI:
/// - Menampilkan ringkasan data pengunjung dalam bentuk card
/// - Digunakan di Home screen dan Data screen
/// - Warna dan label berubah sesuai status pengunjung
///
/// LOGIKA STATUS → WARNA & LABEL:
///
/// | Status            | Label             | Background       | Text Color    |
/// |-------------------|-------------------|------------------|---------------|
/// | masuk             | Data Masuk        | Putih            | Hitam         |
/// | dalam kunjungan   | Dalam Kunjungan   | Hijau muda       | Hijau tua     |
/// | data ditolak      | Data Ditolak      | Merah muda/pink  | Pink tua      |
/// | dalam tujuan      | Dalam Tujuan      | Kuning muda      | Orange tua    |
/// | tujuan ditolak    | Tujuan Ditolak    | Abu-abu terang   | Abu-abu tua   |
/// | selesai           | Selesai           | Putih            | Abu-abu       |
///
/// INFO YANG DITAMPILKAN:
/// - Nama utama pengunjung
/// - Alamat/PT atau Keterangan (tergantung status_kunjungan)
/// - Info kendaraan (jenis + nomor)
/// - Pos tujuan
///
/// LABEL DINAMIS:
/// - Jika status_kunjungan = "Lainnya" → label "Keterangan"
/// - Selain itu → label "Alamat/PT"
///
/// =============================================================================
library;

// lib/widgets/visitor_card_home.dart
import 'package:flutter/material.dart';
import '../models/visitor_model.dart';
import '../utils/constants.dart';

// =============================================================================
// WIDGET - VisitorCardHome
// =============================================================================
class VisitorCardHome extends StatelessWidget {
  final VisitorModel visitor; // Data pengunjung
  final VoidCallback onTap; // Callback saat card di-tap

  const VisitorCardHome({
    super.key,
    required this.visitor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // -------------------------------------------------------------------------
    // MAPPING STATUS → TITLE & WARNA
    // Setiap status memiliki kombinasi warna dan label yang berbeda
    // -------------------------------------------------------------------------
    String title = 'Data Masuk'; // Label default
    Color bgColor = Colors.white; // Warna background card
    Color textColor = Colors.black87; // Warna text title

    // Switch berdasarkan status visitor
    switch (visitor.status) {
      case STATUS_MASUK:
        // Baru masuk, belum diproses siapapun
        title = 'Data Masuk';
        bgColor = Colors.white;
        textColor = Colors.black87;
        break;

      case STATUS_DALAM_KUNJUNGAN:
        // Sudah diterima pos utama, sedang dalam area komplek
        title = 'Dalam Kunjungan';
        bgColor = Colors.green.shade300; // Hijau kental
        textColor = Colors.black87;
        break;

      case STATUS_DATA_DITOLAK:
        // Ditolak oleh pos utama
        title = 'Data Ditolak';
        bgColor = Colors.red.shade300; // Merah kental
        textColor = Colors.black87;
        break;

      case STATUS_DALAM_TUJUAN:
        // Sudah diterima pos tujuan, sedang di pos tujuan
        title = 'Dalam Pos Tujuan';
        bgColor = Colors.orange.shade300; // Orange kental
        textColor = Colors.black87;
        break;

      case STATUS_TUJUAN_DITOLAK:
        // Ditolak oleh pos tujuan
        title = 'Tujuan Ditolak';
        bgColor = const Color(0xFFF0F0F0); // Abu-abu terang
        textColor = Colors.grey.shade800;
        break;

      case STATUS_SELESAI:
        // Sudah checkout dari pos utama
        title = 'Selesai';
        bgColor = Colors.white;
        textColor = Colors.grey.shade700;
        break;

      default:
        // Status tidak dikenal
        title = 'Pending';
        bgColor = Colors.white;
        textColor = Colors.black87;
    }

    // -------------------------------------------------------------------------
    // BUILD CARD UI
    // -------------------------------------------------------------------------
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 5,
      color: bgColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap, // Callback saat card di-tap
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title dengan status
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 12),

              // Info rows dengan colon yang sejajar
              // buildInfoRow dari constants.dart
              buildInfoRow('Nama', visitor.displayName),

              // Label dinamis: Keterangan (untuk Lainnya) atau Alamat/PT
              buildInfoRow(
                visitor.statusKunjungan == 'Lainnya'
                    ? 'Keterangan'
                    : 'Alamat/PT',
                visitor.company,
              ),

              // Info kendaraan
              buildInfoRow('Kendaraan', visitor.vehicleInfo),

              // Pos tujuan (dari detail yang di-fetch dari API)
              buildInfoRow('Tujuan', visitor.destinationSummary),
            ],
          ),
        ),
      ),
    );
  }
}
