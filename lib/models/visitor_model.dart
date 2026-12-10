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
      month:
          (json['bulan'] ?? json['month'] ?? json['anomaly_month'])
              ?.toString() ??
          '',
      reason:
          (json['alasan'] ?? json['reason'] ?? json['anomaly_reason'])
              ?.toString() ??
          '',
      reviewStatus:
          (json['status_teguran'] ?? json['review_status'])?.toString() ?? '',
      score: double.tryParse((json['skor'] ?? json['score'])?.toString() ?? ''),
      securityNote:
          (json['catatan_security'] ?? json['security_note'])?.toString() ?? '',
      securityBy:
          (json['security_by'] ?? json['security_by_name'])?.toString() ?? '',
    );
  }
}

class VisitorModel {
  final int id;
  final String nama;
  final String? namaLainnya;
  final String statusKunjungan;
  final String status;
  final String barcode;
  final DateTime waktuMasuk;
  final DateTime? waktuKeluar;
  final String? jenisKendaraan;
  final String? nomorKendaraan;
  final String? keterangan;
  final String? alasanSelesai;
  final String? alamatPt;
  final VisitorAnomaly? anomaly;
  final List<dynamic> tujuan;
  final int? jumlahPengunjung;
  final String? bertemu;
  final String? bagian;
  final String? keperluan;
  final List<VisitDestination> destinations;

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

  /// Nama utama. Nama rombongan disimpan terpisah di [additionalVisitorNames].
  String get displayName =>
      nama.trim().isNotEmpty ? nama.trim() : (namaLainnya?.trim() ?? '');

  List<String> get additionalVisitorNames => (namaLainnya ?? '')
      .split(RegExp(r'[,;\n\r]+'))
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty && name != displayName)
      .toSet()
      .toList();

  /// Alamat perusahaan atau keterangan kunjungan.
  String get company =>
      alamatPt?.isNotEmpty == true ? alamatPt! : (keterangan ?? '-');

  /// Jenis dan nomor kendaraan, atau tanda hubung jika tidak tersedia.
  String get vehicleInfo {
    final List<String> parts = [];
    if (jenisKendaraan?.isNotEmpty == true) parts.add(jenisKendaraan!);
    if (nomorKendaraan?.isNotEmpty == true) parts.add(nomorKendaraan!);
    return parts.isEmpty ? '-' : parts.join(' ');
  }

  /// Daftar tujuan kunjungan.
  String get destination => destinations.isNotEmpty
      ? destinations
            .map((item) => item.pos)
            .where((pos) => pos.isNotEmpty)
            .join(', ')
      : (tujuan.isNotEmpty ? tujuan.join(', ') : '-');

  String get jumlahText => jumlahPengunjung?.toString() ?? '1';

  /// Tujuan yang masih menunggu untuk diproses.
  List<VisitDestination> get pendingDestinations =>
      destinations.where((item) => item.isWaiting).toList();

  /// Tujuan berikutnya yang belum selesai.
  VisitDestination? get nextDestination {
    for (final destination in destinations) {
      if (!destination.isComplete) return destination;
    }
    return null;
  }

  bool get destinationsComplete => destinations.isEmpty
      ? tujuan.isEmpty
      : destinations.every((item) => item.isComplete);

  /// Nama setiap pos beserta status prosesnya.
  String get destinationSummary {
    if (destinations.isEmpty) return destination;
    return destinations
        .map(
          (item) => '${item.pos.isEmpty ? 'Pos' : item.pos} (${item.status})',
        )
        .join(', ');
  }

  /// Membaca data pengunjung dari response API, termasuk format tujuan lama.
  factory VisitorModel.fromJson(Map<String, dynamic> json) {
    List<dynamic> parsedTujuan = [];
    if (json['tujuan'] != null) {
      if (json['tujuan'] is List) {
        parsedTujuan = json['tujuan'];
      } else if (json['tujuan'] is String) {
        try {
          parsedTujuan = jsonDecode(json['tujuan'] as String);
        } catch (e) {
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
      anomaly: (json['anomali'] ?? json['anomaly']) is Map
          ? VisitorAnomaly.fromJson(
              Map<String, dynamic>.from(
                (json['anomali'] ?? json['anomaly']) as Map,
              ),
            )
          : null,
      destinations: destinations,
    );
  }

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

  @override
  String toString() {
    return 'VisitorModel{id: $id, nama: $displayName, status: $status, barcode: $barcode}';
  }
}
