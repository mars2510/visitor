import 'package:flutter/material.dart';
import '../models/visit_destination.dart';
import '../models/visitor_model.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import 'visitor_action_dialogs.dart';
import 'wrong_destination_dialog.dart';
import 'visitor_name_info.dart';

class ScanDetailDialog {
  static void show(
    BuildContext context,
    VisitorModel visitor,
    String userRole,
    String userPos, {
    VisitDestination? destination,
    required VoidCallback onSuccess,
  }) {
    final isMainPost = userRole == 'utama';
    final canCheckInMain = isMainPost && visitor.status == STATUS_MASUK;
    final canCheckOut =
        isMainPost &&
        visitor.status == STATUS_DALAM_KUNJUNGAN &&
        visitor.destinationsComplete;
    final canCompleteMain =
        isMainPost &&
        visitor.status == STATUS_DALAM_KUNJUNGAN &&
        !visitor.destinationsComplete;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Expanded(
              child: Text(
                isMainPost ? 'Data Pengunjung' : 'Validasi Pos Tujuan',
              ),
            ),
            if (isMainPost && visitor.anomaly != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'ANOMALI',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isMainPost && visitor.anomaly != null) ...[
                buildInfoRow('Anomali bulan', visitor.anomaly!.month),
                buildInfoRow('Alasan anomali', visitor.anomaly!.reason),
                if (visitor.anomaly!.reviewStatus == 'Menunggu persetujuan')
                  buildInfoRow(
                    'Review admin',
                    'Catatan masuk sudah dikirim; menunggu persetujuan.',
                  ),
                const Divider(),
              ],
              buildInfoRow('Status', visitor.status),
              buildVisitorNameInfo(visitor),
              buildInfoRow(
                visitor.statusKunjungan == 'Lainnya'
                    ? 'Keterangan'
                    : 'Alamat/PT',
                visitor.company,
              ),
              buildInfoRow('Kendaraan', visitor.vehicleInfo),
              buildInfoRow('Jumlah', '${visitor.jumlahText} orang'),
              if (visitor.alasanSelesai?.isNotEmpty == true)
                buildInfoRow('Alasan selesai', visitor.alasanSelesai!),
              const Divider(),
              ...visitor.destinations.map(_destinationInfo),
              if (!isMainPost && destination == null)
                const Text(
                  'Tujuan untuk pos ini tidak ditemukan.',
                  style: TextStyle(color: Colors.red),
                ),
              if (!isMainPost && destination != null && destination.id == null)
                const Text(
                  'Data tujuan belum memiliki ID dari server; aksi belum dapat dikirim.',
                  style: TextStyle(color: Colors.red),
                ),
              if (!isMainPost)
                const Text(
                  'Barcode berhasil divalidasi. Status kunjungan telah diperbarui.',
                  style: TextStyle(color: Colors.green),
                ),
              if (isMainPost &&
                  visitor.status == STATUS_DALAM_KUNJUNGAN &&
                  visitor.destinations.any((item) => !item.isComplete))
                const Text(
                  'Tujuan masih belum selesai. Untuk mengakhiri kunjungan lebih '
                  'awal, gunakan tombol Selesaikan Kunjungan dan isi alasannya.',
                  style: TextStyle(color: Colors.orange),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              if (!isMainPost) onSuccess();
            },
            child: const Text('Tutup'),
          ),
          if (canCheckInMain)
            _actionButton(
              label: visitor.anomaly == null ? 'Terima' : 'Setujui',
              color: Colors.green,
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_CHECKIN_MAIN,
              userPos: userPos,
              onSuccess: onSuccess,
              successMessage: 'Status menjadi Dalam Kunjungan',
            ),
          if (canCheckInMain)
            _actionButton(
              label: 'Tolak',
              color: Colors.red,
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_TOLAK_MAIN,
              userPos: userPos,
              onSuccess: onSuccess,
              successMessage: 'Data pengunjung ditolak',
            ),
          if (canCheckOut)
            _actionButton(
              label: 'Keluar Komplek',
              color: Colors.orange,
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_CHECKOUT_MAIN,
              userPos: userPos,
              onSuccess: onSuccess,
              successMessage: 'Kunjungan selesai',
            ),
          if (canCompleteMain)
            _actionButton(
              label: 'Selesaikan Kunjungan',
              color: Colors.deepOrange,
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_COMPLETE_MAIN,
              userPos: userPos,
              onSuccess: onSuccess,
              successMessage: 'Kunjungan selesai dengan alasan tercatat',
            ),
        ],
      ),
    );
  }

  static Widget _destinationInfo(VisitDestination destination) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildInfoRow('Tujuan', destination.pos),
          buildInfoRow('Progres', destination.status),
          if (destination.bertemu?.isNotEmpty == true)
            buildInfoRow('Bertemu', destination.bertemu!),
          if (destination.bagian?.isNotEmpty == true)
            buildInfoRow('Bagian', destination.bagian!),
          if (destination.keperluan?.isNotEmpty == true)
            buildInfoRow('Keperluan', destination.keperluan!),
        ],
      ),
    );
  }

  static Widget _actionButton({
    required String label,
    required Color color,
    required BuildContext context,
    required BuildContext dialogContext,
    required VisitorModel visitor,
    required String action,
    required String userPos,
    required VoidCallback onSuccess,
    required String successMessage,
    VisitDestination? destination,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: color),
      onPressed: () async {
        String? completionReason;
        String? anomalyNote;
        var actionToSend = action;
        if (action == ACTION_CHECKIN_MAIN && visitor.anomaly != null) {
          anomalyNote = await promptAnomalyEntryNote(
            dialogContext,
            month: visitor.anomaly!.month,
            reason: visitor.anomaly!.reason,
          );
          if (anomalyNote == null || !context.mounted) return;
          actionToSend = ACTION_CHECKIN_ANOMALY_MAIN;
        }
        if (action == ACTION_COMPLETE_MAIN) {
          completionReason = await promptCompletionReason(dialogContext);
          if (completionReason == null || !context.mounted) return;
        } else if (action == ACTION_CHECKOUT_MAIN) {
          final confirmed = await confirmCheckout(dialogContext);
          if (!confirmed || !context.mounted) return;
        }
        Navigator.pop(dialogContext);
        try {
          final response = await ApiService.updateStatus(
            barcode: visitor.barcode,
            action: actionToSend,
            destinationId: destination?.id,
            posId: userPos,
            completionReason: completionReason,
            anomalyMonth: anomalyNote == null ? null : visitor.anomaly?.month,
            securityNote: anomalyNote,
          );
          if (!context.mounted) return;
          if (response?['status'] == 'success' ||
              response?['success'] == true) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(successMessage)));
            onSuccess();
          } else {
            final message =
                response?['message']?.toString() ?? 'Aksi tidak berhasil';
            if (isWrongDestinationMessage(message)) {
              await showWrongDestinationDialog(
                context,
                destinations: visitor.destinations,
                visitorName: visitor.displayName,
                barcode: visitor.barcode,
                serverMessage: message,
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(message), backgroundColor: Colors.red),
              );
            }
          }
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal mengirim aksi: $error'),
              backgroundColor: Colors.red,
            ),
          );
        }
      },
      child: Text(label),
    );
  }
}
