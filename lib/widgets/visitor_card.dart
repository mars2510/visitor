// lib/widgets/visitor_card.dart
import 'package:flutter/material.dart';
import '../models/visitor_model.dart';
import '../utils/constants.dart';

class VisitorCard extends StatelessWidget {
  final VisitorModel visitor;
  final VoidCallback onTap;

  const VisitorCard({super.key, required this.visitor, required this.onTap});

  @override
  Widget build(BuildContext context) {
    Color bgColor = Colors.white;
    String title = 'SELESAI';
    Color titleColor = Colors.grey;

    if (visitor.status == STATUS_DALAM_KUNJUNGAN) {
      bgColor = Colors.green.shade300; // Lebih kental
      title = 'DALAM KUNJUNGAN';
      titleColor = Colors.green.shade900;
    } else if (visitor.status == STATUS_DATA_DITOLAK) {
      bgColor = Colors.red.shade300; // Lebih kental
      title = 'DITOLAK';
      titleColor = Colors.red.shade900;
    } else if (visitor.status == STATUS_DALAM_TUJUAN) {
      bgColor = Colors.yellow.shade400; // Lebih kental
      title = 'DALAM POS TUJUAN';
      titleColor = Colors.orange.shade900;
    } else if (visitor.status == STATUS_SELESAI) {
      bgColor = Colors.grey.shade200; // Sedikit abu-abu bukan putih polos
      title = 'SELESAI';
      titleColor = Colors.grey.shade800;
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 4,
      color: bgColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: titleColor),
              ),
              const SizedBox(height: 10),
              _row('Status', visitor.statusKunjungan),
              _row('Nama', visitor.displayName),
              _row('Kendaraan', visitor.vehicleInfo),
              _row('Tujuan', visitor.destinationSummary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87, fontSize: 14.5),
            ),
          ),
          const Text(': ', style: TextStyle(fontSize: 14.5)),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(fontSize: 14.5, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}