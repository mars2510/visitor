import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../services/api_service.dart';
import '../models/visit_destination.dart';
import '../models/visitor_model.dart';
import '../widgets/scan_detail_dialog.dart';
import '../widgets/pos_account_menu.dart';
import '../widgets/wrong_destination_dialog.dart';
import '../widgets/reenter_destination_dialog.dart';
import '../utils/constants.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  late MobileScannerController controller;
  bool processing = false;
  String userPos = '';
  String userRole = 'utama';

  @override
  void initState() {
    super.initState();
    _loadUser();
    if (!kIsWeb) {
      controller = MobileScannerController();
    }
  }

  @override
  void dispose() {
    if (!kIsWeb) controller.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final connected = await ApiService.testConnection();
    if (mounted) {
      if (!connected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('⚠️ Koneksi API bermasalah, mencoba fallback...'),
          ),
        );
      } else {
        debugPrint('DEBUG ScanScreen: API connection OK');
      }
    }
  }

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    await getPosMap();
    if (!mounted) return;
    setState(() {
      userPos = prefs.getString('user_pos') ?? '';
      userRole = prefs.getString('user_role') ?? 'utama';
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _testConnection();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [PosAccountMenu(posCode: userPos)],
      ),
      body: kIsWeb ? _buildWebScanner() : _buildMobileScanner(),
    );
  }

  Widget _buildWebScanner() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.qr_code_2, size: 80, color: primaryColor),
          const SizedBox(height: 24),
          const Text(
            'Scan Mode',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Input barcode pengunjung untuk review',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: processing ? null : () => _showBarcodeInput(),
            icon: const Icon(Icons.edit),
            label: const Text('Input Barcode'),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileScanner() {
    return Stack(
      children: [
        if (!kIsWeb)
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
            onDetectError: (error, stackTrace) {
              debugPrint('Scanner detection error: $error\n$stackTrace');
            },
            errorBuilder: (context, error) {
              final details = error.errorDetails;
              final detailLines = [
                if (details?.message case final String message
                    when message.isNotEmpty)
                  message,
                if (details?.code case final String code when code.isNotEmpty)
                  'Kode: $code',
                if (details?.details case final Object value) 'Detail: $value',
              ];
              final message =
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                  ? 'Izin kamera ditolak. Aktifkan izin kamera untuk aplikasi ini.'
                  : 'Kamera gagal dibuka (${error.errorCode.name}).';
              return ColoredBox(
                color: Colors.black,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.white,
                          size: 40,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          [message, ...detailLines].join('\n'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        Center(
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 4),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        Positioned(
          bottom: 40,
          left: 20,
          right: 20,
          child: Column(
            children: [
              Text(
                processing ? 'Memproses...' : 'Arahkan kamera ke QR Code',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: processing ? null : () => _showBarcodeInput(),
                icon: const Icon(Icons.edit),
                label: const Text('Input Manual'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showBarcodeInput() async {
    final TextEditingController inputController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Input Barcode'),
        content: TextField(
          controller: inputController,
          decoration: const InputDecoration(
            hintText: 'Masukkan barcode dari QR registrasi',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (val) {
            Navigator.pop(ctx);
            if (val.isNotEmpty) {
              _onDetect(
                BarcodeCapture(
                  barcodes: [
                    Barcode(
                      rawValue: val,
                      format: BarcodeFormat.unknown,
                      displayValue: val,
                    ),
                  ],
                ),
              );
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (inputController.text.isNotEmpty) {
                _onDetect(
                  BarcodeCapture(
                    barcodes: [
                      Barcode(
                        rawValue: inputController.text,
                        format: BarcodeFormat.unknown,
                        displayValue: inputController.text,
                      ),
                    ],
                  ),
                );
              }
            },
            child: const Text('Proses'),
          ),
        ],
      ),
    );
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (processing) return;
    if (capture.barcodes.isEmpty) return;

    processing = true;
    try {
      if (!kIsWeb) {
        await controller.stop();
      }
    } catch (e) {
      debugPrint('Error stopping scanner: $e');
    }

    try {
      final Barcode first = capture.barcodes.first;
      final code = (first.rawValue ?? '').trim();
      String barcode = code;
      // QR bisa berisi beberapa baris; ambil kode dari baris "Barcode:".
      if (!barcode.toUpperCase().startsWith('BC')) {
        final lines = code.split(RegExp(r'\r?\n'));
        final found = lines.firstWhere(
          (line) => line.trim().toUpperCase().startsWith('BARCODE:'),
          orElse: () => '',
        );
        if (found.isNotEmpty) {
          barcode = found.split(':').last.trim();
        }
      }
      if (barcode.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Barcode tidak boleh kosong')),
          );
        }
        processing = false;
        await Future.delayed(const Duration(milliseconds: 500));
        try {
          if (!kIsWeb) await controller.start();
        } catch (_) {}
        return;
      }

      final res = await ApiService.getVisitor(barcode);
      if (!mounted) {
        processing = false;
        return;
      }

      if (res['status'] != 'success' || res['data'] == null) {
        if (mounted) {
          final message =
              res['message']?.toString() ?? 'Pengunjung tidak ditemukan';
          if (isWrongDestinationMessage(message)) {
            VisitorModel? scannedVisitor;
            String? visitorName;
            List<VisitDestination> destinations = const [];
            try {
              final visitors = await ApiService.getTodayVisitors();
              for (final item in visitors.whereType<Map>()) {
                final visitor = VisitorModel.fromJson(
                  Map<String, dynamic>.from(item),
                );
                if (visitor.barcode == barcode) {
                  scannedVisitor = visitor;
                  visitorName = visitor.displayName;
                  destinations = visitor.destinations;
                  break;
                }
              }
            } catch (error) {
              debugPrint(
                'Tidak dapat memuat detail untuk popup pos tujuan: $error',
              );
            }
            if (!mounted) {
              processing = false;
              return;
            }
            VisitDestination? completedDestination;
            if (userRole != 'utama') {
              for (final destination in destinations) {
                if (destination.matchesPos(userPos, getPosName(userPos)) &&
                    destination.isComplete) {
                  completedDestination = destination;
                  break;
                }
              }
            }
            if (scannedVisitor != null && completedDestination != null) {
              final visitorForReentry = scannedVisitor;
              final destinationForReentry = completedDestination;
              final messenger = ScaffoldMessenger.of(context);
              final reentered = await showReenterDestinationDialog(
                context,
                visitor: visitorForReentry,
                destination: destinationForReentry,
                userPos: userPos,
              );
              if (!mounted) {
                processing = false;
                return;
              }
              if (reentered == true) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Pengunjung masuk kembali ke pos ini'),
                  ),
                );
              }
            } else {
              await showWrongDestinationDialog(
                context,
                destinations: destinations,
                visitorName: visitorName,
                serverMessage: message,
                barcode: barcode,
              );
            }
          } else {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(message)));
          }
        }
        processing = false;
        await Future.delayed(const Duration(milliseconds: 500));
        try {
          if (!kIsWeb) await controller.start();
        } catch (_) {}
        return;
      }

      try {
        final visitorData = Map<String, dynamic>.from(res['data'] as Map);
        var visitor = VisitorModel.fromJson(visitorData);
        if (userRole == 'utama' &&
            visitor.status == STATUS_MASUK &&
            visitor.anomaly == null) {
          try {
            final anomalyData = await ApiService.getVisitorAnomaly(barcode);
            if (anomalyData != null) {
              visitorData['anomali'] = anomalyData;
              visitor = VisitorModel.fromJson(visitorData);
            }
          } catch (error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Gagal memeriksa status anomali: $error'),
                ),
              );
            }
          }
        }
        if (!mounted) {
          processing = false;
          return;
        }

        final namaPosUser = getPosName(userPos);
        final matchingDestinations = visitor.destinations
            .where((item) => item.matchesPos(userPos, namaPosUser))
            .toList();
        final activeDestinations = matchingDestinations
            .where((item) => item.isInDestination)
            .toList();
        final pendingDestinations = matchingDestinations
            .where((item) => item.isWaiting)
            .toList();
        final VisitDestination? destination = activeDestinations.isNotEmpty
            ? activeDestinations.first
            : pendingDestinations.isNotEmpty
            ? pendingDestinations.first
            : matchingDestinations.isNotEmpty
            ? matchingDestinations.first
            : null;

        if (userRole != 'utama') {
          if (destination == null) {
            if (mounted) {
              await showWrongDestinationDialog(
                context,
                destinations: visitor.destinations,
                visitorName: visitor.displayName,
                barcode: visitor.barcode,
              );
            }
            processing = false;
            await Future.delayed(const Duration(milliseconds: 500));
            try {
              if (!kIsWeb) await controller.start();
            } catch (_) {}
            return;
          }

          if (destination.isComplete) {
            final messenger = ScaffoldMessenger.of(context);
            final reentered = await showReenterDestinationDialog(
              context,
              visitor: visitor,
              destination: destination,
              userPos: userPos,
            );
            if (!mounted) {
              processing = false;
              return;
            }
            if (reentered == true) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Pengunjung masuk kembali ke pos ini'),
                ),
              );
            }
            processing = false;
            await Future.delayed(const Duration(milliseconds: 500));
            try {
              if (!kIsWeb) await controller.start();
            } catch (_) {}
            return;
          }
        }

        if (!mounted) {
          processing = false;
          return;
        }

        ScanDetailDialog.show(
          context,
          visitor,
          userRole,
          userPos,
          destination: destination,
          onSuccess: () async {
            processing = false;
            await Future.delayed(const Duration(milliseconds: 500));
            try {
              if (!kIsWeb && mounted) await controller.start();
            } catch (_) {}
          },
        );
      } catch (e) {
        debugPrint('ERROR parsing visitor or getting detail: $e');
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Error Data Pengunjung'),
              content: Text('Terjadi error parsing data: $e'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          );
        }
        processing = false;
        await Future.delayed(const Duration(milliseconds: 500));
        try {
          if (!kIsWeb) await controller.start();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Error in _onDetect: $e');
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Error Scan'),
            content: Text('Terjadi error: $e'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
      }
      processing = false;
      try {
        if (!kIsWeb) await controller.start();
      } catch (_) {}
    }
  }
}
