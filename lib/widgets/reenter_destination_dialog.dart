import 'package:flutter/material.dart';
import '../models/visit_destination.dart';
import '../models/visitor_model.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';

Future<bool?> showReenterDestinationDialog(
  BuildContext context, {
  required VisitorModel visitor,
  required VisitDestination destination,
  required String userPos,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _ReenterDestinationDialog(
      visitor: visitor,
      destination: destination,
      userPos: userPos,
    ),
  );
}

class _ReenterDestinationDialog extends StatefulWidget {
  const _ReenterDestinationDialog({
    required this.visitor,
    required this.destination,
    required this.userPos,
  });

  final VisitorModel visitor;
  final VisitDestination destination;
  final String userPos;

  @override
  State<_ReenterDestinationDialog> createState() =>
      _ReenterDestinationDialogState();
}

class _ReenterDestinationDialogState extends State<_ReenterDestinationDialog> {
  bool _submitting = false;
  String? _errorMessage;

  Future<void> _reenter() async {
    final destinationId = widget.destination.id;
    if (destinationId == null) {
      setState(() {
        _errorMessage = 'ID tujuan tidak tersedia; silakan muat ulang data.';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiService.updateStatus(
        barcode: widget.visitor.barcode,
        action: ACTION_CHECKIN_DEST,
        destinationId: destinationId,
        posId: widget.userPos,
      );
      if (!mounted) return;

      if (response?['status'] == 'success' || response?['success'] == true) {
        Navigator.pop(context, true);
        return;
      }

      setState(() {
        _submitting = false;
        _errorMessage =
            response?['message']?.toString() ??
            'Gagal mengaktifkan kembali tujuan di pos ini.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = 'Gagal mengaktifkan kembali tujuan: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kunjungan Pos Selesai'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pengunjung telah selesai melakukan kunjungan di pos ini.',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.visitor.displayName} - ${widget.destination.pos}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
      actions: [
        OutlinedButton.icon(
          onPressed: _submitting ? null : _reenter,
          icon: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.error_outline),
          label: const Text('Masuk kembali'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.deepOrange,
            side: const BorderSide(color: Colors.deepOrange),
          ),
        ),
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context, false),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}
