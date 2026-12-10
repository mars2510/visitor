import 'package:flutter/material.dart';

import '../models/visitor_model.dart';
import '../utils/constants.dart';

class VisitorCardHome extends StatelessWidget {
  final VisitorModel visitor;
  final VoidCallback onTap;

  const VisitorCardHome({
    super.key,
    required this.visitor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    String title = 'Data Masuk';
    Color bgColor = Colors.white;
    Color textColor = Colors.black87;

    switch (visitor.status) {
      case STATUS_MASUK:
        title = 'Data Masuk';
        bgColor = Colors.white;
        textColor = Colors.black87;
        break;

      case STATUS_DALAM_KUNJUNGAN:
        title = 'Dalam Kunjungan';
        bgColor = Colors.green.shade300;
        textColor = Colors.black87;
        break;

      case STATUS_DATA_DITOLAK:
        title = 'Data Ditolak';
        bgColor = Colors.red.shade300;
        textColor = Colors.black87;
        break;

      case STATUS_DALAM_TUJUAN:
        title = 'Dalam Pos Tujuan';
        bgColor = Colors.orange.shade300;
        textColor = Colors.black87;
        break;

      case STATUS_TUJUAN_DITOLAK:
        title = 'Tujuan Ditolak';
        bgColor = const Color(0xFFF0F0F0);
        textColor = Colors.grey.shade800;
        break;

      case STATUS_SELESAI:
        title = 'Selesai';
        bgColor = Colors.white;
        textColor = Colors.grey.shade700;
        break;

      default:
        title = 'Pending';
        bgColor = Colors.white;
        textColor = Colors.black87;
    }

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
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 12),

              buildInfoRow('Nama', visitor.displayName),
              buildInfoRow(
                visitor.statusKunjungan == 'Lainnya'
                    ? 'Keterangan'
                    : 'Alamat/PT',
                visitor.company,
              ),
              buildInfoRow('Kendaraan', visitor.vehicleInfo),
              buildInfoRow('Tujuan', visitor.destinationSummary),
            ],
          ),
        ),
      ),
    );
  }
}
