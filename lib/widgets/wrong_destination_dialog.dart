import 'package:flutter/material.dart';
import '../models/visit_destination.dart';

bool isWrongDestinationMessage(String message) {
  final normalized = message.toLowerCase();
  return normalized.contains('tujuan tidak sesuai') ||
      normalized.contains('pos tidak sesuai') ||
      normalized.contains('bukan pos tujuan') ||
      normalized.contains('bukan pos yang sesuai');
}

Future<void> showWrongDestinationDialog(
  BuildContext context, {
  List<VisitDestination> destinations = const [],
  String? visitorName,
  String? barcode,
  String? serverMessage,
}) {
  final expectedPos = destinations
      .map((destination) => destination.pos.trim())
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();
  final displayedDestinations = expectedPos.isNotEmpty
      ? expectedPos
      : _destinationNamesFromMessage(serverMessage ?? '');

  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.deepOrange, size: 22),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Pos Tujuan Tidak Sesuai',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (barcode?.isNotEmpty == true)
              _visitorDetail('Barcode', barcode!, isMuted: true),
            if (visitorName?.isNotEmpty == true)
              _visitorDetail('Nama', visitorName!, isBold: true),
            const SizedBox(height: 4),
            const Text(
              'Tujuan Pos pengunjung sebenarnya :',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 6),
            if (displayedDestinations.isEmpty)
              _destinationCard(
                serverMessage ??
                    'Data pos tujuan tidak tersedia. Periksa detail kunjungan.',
              )
            else
              for (final pos in displayedDestinations) ...[
                _destinationCard(pos),
                if (pos != displayedDestinations.last)
                  const SizedBox(height: 5),
              ],
            const SizedBox(height: 10),
            const Text(
              'Silakan arahkan pengunjung ke pos yang tertera.',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Colors.blue,
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}

List<String> _destinationNamesFromMessage(String message) {
  final match = RegExp(
    r'(?:pengunjung\s+harus\s+menuju|harus\s+menuju)\s*:\s*(.+)$',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(message);
  if (match == null) return const [];

  return match
      .group(1)!
      .replaceFirst(RegExp(r'[.!?]+\s*$'), '')
      .split(RegExp(r'\s*[,;]\s*'))
      .map((name) => name.trim())
      .where((name) => name.isNotEmpty)
      .toSet()
      .toList();
}

Widget _visitorDetail(
  String label,
  String value, {
  bool isBold = false,
  bool isMuted = false,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 1),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 58,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isMuted ? Colors.black54 : Colors.black87,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
        const Text(': ', style: TextStyle(fontSize: 11)),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 11,
              color: isMuted ? Colors.black54 : Colors.black87,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _destinationCard(String name) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF5E5),
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: const Color(0xFFFFCC80)),
    ),
    child: Text(
      name,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
    ),
  );
}
