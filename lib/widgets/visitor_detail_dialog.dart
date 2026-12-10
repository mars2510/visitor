import 'package:flutter/material.dart';
import '../models/visit_destination.dart';
import '../models/visitor_model.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import 'visitor_action_dialogs.dart';
import 'visitor_name_info.dart';

class VisitorDetailDialog {
  static void show(
    BuildContext context,
    VisitorModel visitor,
    String userRole,
    String userPos, {
    required VoidCallback? onSuccess,
    bool fromDataPage = false,
    VisitorAnomaly? anomaly,
  }) {
    final isMainPost = userRole == 'utama';
    final visitorAnomaly = anomaly ?? visitor.anomaly;
    final posName = getPosName(userPos);
    final matchingDestinations = visitor.destinations
        .where((item) => item.matchesPos(userPos, posName))
        .toList();
    final activeDestinations = matchingDestinations
        .where((item) => item.isInDestination)
        .toList();
    final pendingDestinations = matchingDestinations
        .where((item) => item.isWaiting)
        .toList();
    final VisitDestination? targetDestination = activeDestinations.isNotEmpty
        ? activeDestinations.first
        : pendingDestinations.isNotEmpty
        ? pendingDestinations.first
        : null;
    final canCheckInMain = isMainPost && visitor.status == STATUS_MASUK;
    final canCheckOut =
        isMainPost &&
        visitor.status == STATUS_DALAM_KUNJUNGAN &&
        visitor.destinationsComplete;
    final canCompleteMain =
        isMainPost &&
        visitor.status == STATUS_DALAM_KUNJUNGAN &&
        !visitor.destinationsComplete;
    final canCheckInDestination =
        !isMainPost &&
        !fromDataPage &&
        visitor.status == STATUS_DALAM_KUNJUNGAN &&
        targetDestination?.id != null &&
        targetDestination!.isWaiting;
    final canCompleteDestination =
        !isMainPost &&
        targetDestination?.id != null &&
        targetDestination!.isInDestination;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Expanded(child: Text('Data Pengunjung')),
            if (isMainPost && visitorAnomaly != null)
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
              if (isMainPost && visitorAnomaly != null) ...[
                buildInfoRow('Anomali bulan', visitorAnomaly.month),
                buildInfoRow('Alasan anomali', visitorAnomaly.reason),
                if (visitorAnomaly.reviewStatus == 'Menunggu persetujuan')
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
              if (visitor.destinations.isEmpty)
                buildInfoRow('Tujuan', visitor.destination)
              else
                ...visitor.destinations.map(_destinationInfo),
              if (!isMainPost && matchingDestinations.isEmpty)
                const Text(
                  'Tidak ada tujuan kunjungan untuk pos ini.',
                  style: TextStyle(color: Colors.orange),
                ),
              if (!isMainPost &&
                  targetDestination != null &&
                  targetDestination.id == null)
                const Text(
                  'Data tujuan belum memiliki ID dari server; aksi belum dapat dikirim.',
                  style: TextStyle(color: Colors.red),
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
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
          if (canCheckInDestination)
            _actionButton(
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_CHECKIN_DEST,
              destination: targetDestination,
              userPos: userPos,
              onSuccess: onSuccess,
              label: 'Masuk Pos',
              successMessage: 'Status tujuan menjadi Dalam Tujuan',
            ),
          if (canCompleteDestination)
            _actionButton(
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_COMPLETE_DEST,
              destination: targetDestination,
              userPos: userPos,
              onSuccess: onSuccess,
              label: 'Selesai di Pos',
              successMessage:
                  'Tujuan selesai; pengunjung kembali dalam kunjungan',
            ),
          if (canCheckInMain)
            _actionButton(
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              anomaly: visitorAnomaly,
              action: ACTION_CHECKIN_MAIN,
              userPos: userPos,
              onSuccess: onSuccess,
              label: visitorAnomaly == null ? 'Terima' : 'Setujui',
              successMessage: visitorAnomaly == null
                  ? 'Status menjadi Dalam Kunjungan'
                  : 'Pengunjung diizinkan masuk; catatan menunggu approval admin',
            ),
          if (canCheckInMain)
            _actionButton(
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_TOLAK_MAIN,
              userPos: userPos,
              onSuccess: onSuccess,
              label: 'Tolak',
              color: Colors.red,
              successMessage: 'Data pengunjung ditolak',
            ),
          if (canCheckOut)
            _actionButton(
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_CHECKOUT_MAIN,
              userPos: userPos,
              onSuccess: onSuccess,
              label: 'Keluar Komplek',
              color: Colors.orange,
              successMessage: 'Kunjungan selesai',
            ),
          if (canCompleteMain)
            _actionButton(
              context: context,
              dialogContext: dialogContext,
              visitor: visitor,
              action: ACTION_COMPLETE_MAIN,
              userPos: userPos,
              onSuccess: onSuccess,
              label: 'Selesaikan Kunjungan',
              color: Colors.deepOrange,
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
    required BuildContext context,
    required BuildContext dialogContext,
    required VisitorModel visitor,
    required String action,
    required String userPos,
    required VoidCallback? onSuccess,
    required String label,
    required String successMessage,
    VisitDestination? destination,
    Color? color,
    VisitorAnomaly? anomaly,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(backgroundColor: color),
      onPressed: () async {
        String? completionReason;
        String? anomalyNote;
        var actionToSend = action;
        if (action == ACTION_CHECKIN_MAIN && anomaly != null) {
          anomalyNote = await promptAnomalyEntryNote(
            dialogContext,
            month: anomaly.month,
            reason: anomaly.reason,
          );
          if (anomalyNote == null || !context.mounted) return;
          actionToSend = ACTION_CHECKIN_ANOMALY_MAIN;
        }
        if (action == ACTION_COMPLETE_MAIN) {
          completionReason = await promptCompletionReason(dialogContext);
          if (completionReason == null || !context.mounted) return;
        }
        if (action == ACTION_CHECKOUT_MAIN) {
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
            anomalyMonth: anomalyNote == null ? null : anomaly?.month,
            securityNote: anomalyNote,
          );
          if (!context.mounted) return;
          if (response?['status'] == 'success' ||
              response?['success'] == true) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(successMessage)));
            onSuccess?.call();
          } else {
            final message =
                response?['message']?.toString() ?? 'Aksi tidak berhasil';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message), backgroundColor: Colors.red),
            );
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
