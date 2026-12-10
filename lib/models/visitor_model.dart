// ============================================================================
// FILE: visitor_model.dart
// FUNGSI: Model data pengunjung - digunakan di seluruh aplikasi
// ============================================================================
//
// ⚠️ CATATAN MIGRASI KE POSTGRESQL + PYTHON:
// - Struktur JSON harus sama dengan response API Python
// - Nama field (snake_case) harus match dengan kolom database PostgreSQL
// - Jika ada perubahan struktur tabel, update fromJson() dan toJson()
//
// STRUKTUR TABEL 'visitors' DI DATABASE:
// - id                : INT PRIMARY KEY
// - nama              : VARCHAR
// - nama_lainnya      : VARCHAR (nullable)
// - status_kunjungan  : VARCHAR (Tamu Umum, Supplier, dll)
// - status            : VARCHAR (masuk, dalam kunjungan, dll)
// - barcode           : VARCHAR UNIQUE
// - waktu_masuk       : TIMESTAMP
// - waktu_keluar      : TIMESTAMP (nullable)
// - jenis_kendaraan   : VARCHAR (nullable)
// - nomor_kendaraan   : VARCHAR (nullable)
// - keterangan        : TEXT (nullable)
// - tujuan            : JSON/TEXT
// - jumlah_pengunjung : INT
// - bertemu           : VARCHAR (nullable)
// - bagian            : VARCHAR (nullable)
// - keperluan         : TEXT (nullable)
// - alamat_pt         : VARCHAR (nullable)
// - destinations      : Tujuan terstruktur dengan progres independen per tujuan
// ============================================================================

import 'dart:convert';
import 'visit_destination.dart';

class VisitorAnomaly {
  const VisitorAnomaly({
    required this.month,
    required this.reason,
    required this.reviewStatus,
    required this.score,
    required this.securityNote,
    required this.securityBy,
  });

  final String month;
  final String reason;
  final String reviewStatus;
  final double? score;
  final String securityNote;
  final String securityBy;

  factory VisitorAnomaly.fromJson(Map<String, dynamic> json) {
    return VisitorAnomaly(
      month: json['bulan']?.toString() ?? '',
      reason: json['alasan']?.toString() ?? '',
      reviewStatus: json['status_teguran']?.toString() ?? '',
      score: double.tryParse(json['skor']?.toString() ?? ''),
      securityNote: json['catatan_security']?.toString() ?? '',
      securityBy: json['security_by']?.toString() ?? '',
    );
  }
}

class VisitorModel {
  // ==========================================================================
  // FIELD UTAMA - Sesuai dengan kolom di tabel 'visitors'
  // ==========================================================================
  final int id; // ID unik pengunjung
  final String nama; // Nama lengkap
  final String? namaLainnya; // Nama panggilan (opsional)
  final String
  statusKunjungan; // Jenis: Tamu Umum, Supplier, Kontraktor, Lainnya
  final String status; // Status proses: masuk, dalam kunjungan, dll
  final String barcode; // Kode QR unik

  // ==========================================================================
  // WAKTU
  // ==========================================================================
  final DateTime waktuMasuk; // Waktu pendaftaran
  final DateTime? waktuKeluar; // Waktu checkout (null jika belum keluar)

  // ==========================================================================
  // DATA KENDARAAN
  // ==========================================================================
  final String? jenisKendaraan; // Motor, Mobil, Truck, dll
  final String? nomorKendaraan; // Plat nomor

  // ==========================================================================
  // KETERANGAN & ALAMAT
  // ==========================================================================
  final String? keterangan; // Keterangan tambahan / deskripsi
  final String? alasanSelesai; // Alasan Pos 1 mengakhiri kunjungan lebih awal
  final String? alamatPt; // Alamat perusahaan (untuk Supplier/Vendor)
  final VisitorAnomaly? anomaly;

  // ==========================================================================
  // TUJUAN KUNJUNGAN
  // ==========================================================================
  final List<dynamic> tujuan; // List tujuan (bisa lebih dari 1)
  final int? jumlahPengunjung; // Jumlah orang (untuk rombongan)
  final String? bertemu; // Nama orang yang ditemui
  final String? bagian; // Bagian/divisi yang dituju
  final String? keperluan; // Keperluan kunjungan

  // ==========================================================================
  // DATA TAMBAHAN (dari tabel visitor_tujuan_detail)
  // ==========================================================================
  final List<VisitDestination> destinations;

  // ==========================================================================
  // CONSTRUCTOR
  // ==========================================================================
  VisitorModel({
    required this.id,
    required this.nama,
    this.namaLainnya,
    required this.statusKunjungan,
    required this.status,
    required this.barcode,
    required this.waktuMasuk,
    this.waktuKeluar,
    this.jenisKendaraan,
    this.nomorKendaraan,
    this.keterangan,
    this.alasanSelesai,
    required this.tujuan,
    this.jumlahPengunjung,
    this.bertemu,
    this.bagian,
    this.keperluan,
    this.alamatPt,
    this.anomaly,
    List<VisitDestination> destinations = const [],
  }) : destinations = List.of(destinations);

  // ==========================================================================
  // GETTER UNTUK TAMPILAN
  // ==========================================================================

  /// Nama utama pengunjung; nama rombongan ditampilkan terpisah pada detail.
  String get displayName =>
      nama.trim().isNotEmpty ? nama.trim() : (namaLainnya?.trim() ?? '');

  List<String> get additionalVisitorNames => (namaLainnya ?? '')
      .split(RegExp(r'[,;\n\r]+'))
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty && name != displayName)
      .toSet()
      .toList();

  /// Alamat/PT atau Keterangan (untuk label dinamis berdasarkan statusKunjungan)
  /// Jika statusKunjungan = "Lainnya", ini adalah keterangan
  /// Selain itu, ini adalah alamat perusahaan
  String get company =>
      alamatPt?.isNotEmpty == true ? alamatPt! : (keterangan ?? '-');

  /// Info kendaraan: "Motor B 1234 ABC" atau "-"
  String get vehicleInfo {
    final List<String> parts = [];
    if (jenisKendaraan?.isNotEmpty == true) parts.add(jenisKendaraan!);
    if (nomorKendaraan?.isNotEmpty == true) parts.add(nomorKendaraan!);
    return parts.isEmpty ? '-' : parts.join(' ');
  }

  /// Tujuan kunjungan: "Gudang, Kantor Pusat" atau "-"
  String get destination => destinations.isNotEmpty
      ? destinations
            .map((item) => item.pos)
            .where((pos) => pos.isNotEmpty)
            .join(', ')
      : (tujuan.isNotEmpty ? tujuan.join(', ') : '-');

  /// Jumlah pengunjung sebagai teks
  String get jumlahText => jumlahPengunjung?.toString() ?? '1';

  /// Daftar tujuan untuk tampilan.
  String get tujuanDisplay {
    return destination;
  }

  List<VisitDestination> get pendingDestinations =>
      destinations.where((item) => item.isWaiting).toList();

  VisitDestination? get nextDestination {
    for (final destination in destinations) {
      if (!destination.isComplete) return destination;
    }
    return null;
  }

  List<VisitDestination> get activeDestinations =>
      destinations.where((item) => item.isInDestination).toList();

  bool get destinationsComplete => destinations.isEmpty
      ? tujuan.isEmpty
      : destinations.every((item) => item.isComplete);

  String get destinationSummary {
    if (destinations.isEmpty) return destination;
    return destinations
        .map(
          (item) => '${item.pos.isEmpty ? 'Pos' : item.pos} (${item.status})',
        )
        .join(', ');
  }

  // ==========================================================================
  // FACTORY: DARI JSON KE OBJECT
  // ==========================================================================
  /// Membuat VisitorModel dari response API (JSON)
  ///
  /// ⚠️ MIGRASI: Pastikan nama field sesuai dengan response Python API
  factory VisitorModel.fromJson(Map<String, dynamic> json) {
    // Parse field 'tujuan' - bisa berupa List atau String JSON
    List<dynamic> parsedTujuan = [];
    if (json['tujuan'] != null) {
      if (json['tujuan'] is List) {
        parsedTujuan = json['tujuan'];
      } else if (json['tujuan'] is String) {
        try {
          parsedTujuan = jsonDecode(json['tujuan'] as String);
        } catch (e) {
          // Jika gagal parse JSON, jadikan array dengan 1 element
          parsedTujuan = [json['tujuan']];
        }
      }
    }

    final rawDestinations =
        json['destinations'] ??
        json['tujuan_kunjungan'] ??
        json['tujuan_detail'] ??
        (json['tujuan'] is List &&
                (json['tujuan'] as List).any((item) => item is Map)
            ? json['tujuan']
            : null);
    final destinations = rawDestinations is List
        ? rawDestinations
              .whereType<Map>()
              .map(
                (item) =>
                    VisitDestination.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <VisitDestination>[];

    return VisitorModel(
      id: json['id'] ?? 0,
      nama: json['nama'] ?? '',
      namaLainnya: json['nama_lainnya'],
      statusKunjungan: json['status_kunjungan'] ?? 'Tamu Umum',
      status: json['status']?.toString().trim().isNotEmpty == true
          ? json['status']
          : 'masuk',
      barcode: json['barcode'] ?? '',
      waktuMasuk:
          DateTime.tryParse(json['waktu_masuk'] ?? '') ?? DateTime.now(),
      waktuKeluar: json['waktu_keluar'] != null
          ? DateTime.tryParse(json['waktu_keluar'].toString())
          : null,
      jenisKendaraan: json['jenis_kendaraan'],
      nomorKendaraan: json['nomor_kendaraan'],
      keterangan: json['keterangan'],
      alasanSelesai: json['alasan_selesai']?.toString(),
      tujuan: parsedTujuan,
      jumlahPengunjung: json['jumlah_pengunjung'] is int
          ? json['jumlah_pengunjung']
          : int.tryParse('${json['jumlah_pengunjung'] ?? ''}'),
      bertemu: json['bertemu'],
      bagian: json['bagian'],
      keperluan: json['keperluan'],
      alamatPt: json['alamat_pt'],
      anomaly: json['anomali'] is Map
          ? VisitorAnomaly.fromJson(
              Map<String, dynamic>.from(json['anomali'] as Map),
            )
          : null,
      destinations: destinations,
    );
  }

  // ==========================================================================
  // CONVERT KE JSON (untuk kirim ke API)
  // ==========================================================================
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'nama_lainnya': namaLainnya,
      'status_kunjungan': statusKunjungan,
      'status': status,
      'barcode': barcode,
      'waktu_masuk': waktuMasuk.toIso8601String(),
      'waktu_keluar': waktuKeluar?.toIso8601String(),
      'jenis_kendaraan': jenisKendaraan,
      'nomor_kendaraan': nomorKendaraan,
      'keterangan': keterangan,
      'alasan_selesai': alasanSelesai,
      'tujuan': jsonEncode(tujuan),
      'destinations': destinations.map((item) => item.toJson()).toList(),
      'jumlah_pengunjung': jumlahPengunjung,
      'bertemu': bertemu,
      'bagian': bagian,
      'keperluan': keperluan,
      'alamat_pt': alamatPt,
      'anomali': anomaly == null
          ? null
          : {
              'bulan': anomaly!.month,
              'alasan': anomaly!.reason,
              'status_teguran': anomaly!.reviewStatus,
              'skor': anomaly!.score,
              'catatan_security': anomaly!.securityNote,
              'security_by': anomaly!.securityBy,
            },
    };
  }

  // ==========================================================================
  // DEBUG: PRINT OBJECT
  // ==========================================================================
  @override
  String toString() {
    return 'VisitorModel{id: $id, nama: $displayName, status: $status, barcode: $barcode}';
  }
}
