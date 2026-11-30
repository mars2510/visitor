class VisitDestination {
  final int? id;
  final int? posId;
  final String? posCode;
  final String pos;
  final String? bertemu;
  final String? bagian;
  final String? keperluan;
  final String status;

  const VisitDestination({
    this.id,
    this.posId,
    this.posCode,
    required this.pos,
    this.bertemu,
    this.bagian,
    this.keperluan,
    this.status = 'menunggu',
  });

  factory VisitDestination.fromJson(Map<String, dynamic> json) {
    int? parseInt(dynamic value) {
      if (value is int) return value;
      return int.tryParse(value?.toString() ?? '');
    }

    return VisitDestination(
      id: parseInt(json['id'] ?? json['destination_id']),
      posId: parseInt(json['pos_id'] ?? json['id_pos']),
      posCode: (json['pos_code'] ?? json['kode_pos'] ?? json['code'])
          ?.toString(),
      pos: (json['pos'] ?? json['nama_pos'] ?? json['destination_name'] ?? '')
          .toString(),
      bertemu: (json['bertemu_dengan'] ?? json['bertemu'])?.toString(),
      bagian: json['bagian']?.toString(),
      keperluan: json['keperluan']?.toString(),
      status: (json['status'] ?? 'menunggu').toString().trim().toLowerCase(),
    );
  }

  bool get isWaiting =>
      status == 'menunggu' || status == 'pending' || status == 'belum';

  bool get isInDestination =>
      status == 'dalam tujuan' ||
      status == 'dalam_tujuan' ||
      status == 'in_progress';

  bool get isComplete =>
      status == 'selesai' || status == 'completed' || status == 'complete';

  bool matchesPos(String userPos, String resolvedPosName) {
    final normalizedUserPos = userPos.trim().toLowerCase();
    return (posId != null && posId.toString() == normalizedUserPos) ||
        (posCode?.trim().toLowerCase() == normalizedUserPos) ||
        pos.trim().toLowerCase() == normalizedUserPos ||
        pos.trim().toLowerCase() == resolvedPosName.trim().toLowerCase();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'pos_id': posId,
    'pos_code': posCode,
    'pos': pos,
    'bertemu_dengan': bertemu,
    'bagian': bagian,
    'keperluan': keperluan,
    'status': status,
  };
}
