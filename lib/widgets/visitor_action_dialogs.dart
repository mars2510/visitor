import 'package:flutter/material.dart';

Future<bool> confirmCheckout(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text(
          'Apakah kamu yakin ingin menyelesaikan kunjungan dan mencatat '
          'pengunjung keluar komplek?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    ) ??
    false;

Future<String?> promptCompletionReason(BuildContext context) async {
  return showDialog<String>(
    context: context,
    builder: (_) => const _CompletionReasonDialog(),
  );
}

Future<String?> promptAnomalyEntryNote(
  BuildContext context, {
  required String month,
  required String reason,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _AnomalyEntryDialog(month: month, reason: reason),
  );
}

class _AnomalyEntryDialog extends StatefulWidget {
  const _AnomalyEntryDialog({required this.month, required this.reason});

  final String month;
  final String reason;

  @override
  State<_AnomalyEntryDialog> createState() => _AnomalyEntryDialogState();
}

class _AnomalyEntryDialogState extends State<_AnomalyEntryDialog> {
  final formKey = GlobalKey<FormState>();
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Pengunjung Anomali'),
    content: SingleChildScrollView(
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Anomali bulan ${widget.month}: ${widget.reason}'),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Catatan teguran dan arahan security',
                hintText: 'Jelaskan alasan pengunjung diizinkan masuk',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Catatan security wajib diisi'
                  : null,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
      FilledButton(
        onPressed: () {
          if (formKey.currentState?.validate() ?? false) {
            Navigator.pop(context, controller.text.trim());
          }
        },
        child: const Text('Masuk'),
      ),
    ],
  );
}

class _CompletionReasonDialog extends StatefulWidget {
  const _CompletionReasonDialog();

  @override
  State<_CompletionReasonDialog> createState() =>
      _CompletionReasonDialogState();
}

class _CompletionReasonDialogState extends State<_CompletionReasonDialog> {
  final formKey = GlobalKey<FormState>();
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Alasan Menyelesaikan Kunjungan'),
    content: Form(
      key: formKey,
      child: TextFormField(
        controller: controller,
        autofocus: true,
        maxLines: 3,
        maxLength: 500,
        decoration: const InputDecoration(
          labelText: 'Keterangan',
          hintText: 'Contoh: Pihak yang dituju tidak berada di tempat',
          border: OutlineInputBorder(),
          alignLabelWithHint: true,
        ),
        validator: (value) =>
            value == null || value.trim().isEmpty ? 'Alasan wajib diisi' : null,
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      ElevatedButton(
        onPressed: () {
          if (formKey.currentState?.validate() ?? false) {
            Navigator.pop(context, controller.text.trim());
          }
        },
        child: const Text('Simpan'),
      ),
    ],
  );
}
