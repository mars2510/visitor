/// =============================================================================
/// HOME_CONTENT.DART - Konten Halaman Home (Daftar Pengunjung Baru)
/// =============================================================================
///
/// FUNGSI:
/// - Menampilkan daftar pengunjung yang perlu diproses oleh pos saat ini
/// - Filter pos utama memakai status global; pos tujuan memakai progres per tujuan.
/// - Pull-to-refresh untuk update data
/// - Tap card untuk membuka detail popup (VisitorDetailDialog)
///
/// LOGIKA FILTER (PENTING!):
///
/// 1. POS UTAMA (userA):
///    - Tampilkan visitor dengan status = "masuk" (baru check-in)
///    - Visitor ini belum divalidasi sama sekali
///
/// 2. POS TUJUAN:
///    - Tampilkan visitor dalam kunjungan dengan tujuan untuk pos saat ini
///      yang masih berstatus menunggu.
///
/// ALUR STATUS:
/// Status tiap tujuan bergerak independen: menunggu → dalam tujuan → selesai.
///
/// =============================================================================
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../services/api_service.dart';
import '../models/visitor_model.dart';
import '../widgets/visitor_card_home.dart';
import '../widgets/visitor_detail_dialog.dart';
import '../widgets/pos_account_menu.dart';

// =============================================================================
// WIDGET UTAMA - HomeContent
// =============================================================================
class HomeContent extends StatefulWidget {
  const HomeContent({super.key});
  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  // ---------------------------------------------------------------------------
  // STATE
  // ---------------------------------------------------------------------------
  List<VisitorModel> visitors = []; // Daftar visitor yang ditampilkan
  bool loading = true; // Status loading
  String userPos = ''; // Kode pos user (userA/userB/userC)
  String userRole = 'utama'; // Role user (utama/tujuan)

  // ---------------------------------------------------------------------------
  // LIFECYCLE
  // ---------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();
    _loadUserAndData(); // Load data user dari SharedPreferences, lalu fetch visitors
  }

  // ---------------------------------------------------------------------------
  // FUNGSI: Load Data User dari SharedPreferences
  // ---------------------------------------------------------------------------
  Future<void> _loadUserAndData() async {
    final prefs = await SharedPreferences.getInstance();
    await getPosMap();
    // Ambil kode pos dan role yang disimpan saat login
    userPos = prefs.getString('user_pos') ?? '';
    userRole = prefs.getString('user_role') ?? 'utama';
    _refresh(); // Setelah dapat data user, fetch visitors
  }

  // ---------------------------------------------------------------------------
  // FUNGSI: Refresh Data Pengunjung
  //
  // LOGIKA UTAMA FILTERING ADA DI SINI!
  // ---------------------------------------------------------------------------
  Future<void> _refresh() async {
    setState(() => loading = true);

    // Load POS_MAP dari cache/SharedPreferences sebelum filter
    await getPosMap();

    // Ambil semua visitor hari ini dari API
    try {
      final raw = await ApiService.getTodayVisitors();
      final list = <VisitorModel>[];

      for (final json in raw.whereType<Map>()) {
        final visitor = VisitorModel.fromJson(Map<String, dynamic>.from(json));

        if (userRole == 'utama') {
          if (visitor.status == STATUS_MASUK) list.add(visitor);
          continue;
        }

        final posName = getPosName(userPos);
        final nextDestination = visitor.nextDestination;
        final hasPendingDestination =
            nextDestination != null &&
            nextDestination.matchesPos(userPos, posName) &&
            nextDestination.isWaiting;
        if (visitor.status == STATUS_DALAM_KUNJUNGAN && hasPendingDestination) {
          list.add(visitor);
        }
      }

      if (!mounted) return;
      setState(() {
        visitors = list;
        loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat data pengunjung: $error')),
      );
    }
  }

  Future<void> _openVisitorDetail(VisitorModel visitor) async {
    VisitorAnomaly? anomaly;
    if (userRole == 'utama' && visitor.status == STATUS_MASUK) {
      try {
        final anomalyData = await ApiService.getVisitorAnomaly(visitor.barcode);
        if (anomalyData != null) {
          anomaly = VisitorAnomaly.fromJson(anomalyData);
        }
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memeriksa status anomali: $error')),
        );
        return;
      }
    }

    if (!mounted) return;
    VisitorDetailDialog.show(
      context,
      visitor,
      userRole,
      userPos,
      anomaly: anomaly,
      onSuccess: _refresh,
    );
  }

  // ---------------------------------------------------------------------------
  // BUILD UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengunjung Baru'),
        backgroundColor: primaryColor, // Warna dari constants.dart
        foregroundColor: Colors.white,
        actions: [PosAccountMenu(posCode: userPos)],
      ),

      // Body dengan RefreshIndicator (pull-to-refresh)
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: loading
            // Tampilkan loading spinner
            ? const Center(child: CircularProgressIndicator())
            : visitors.isEmpty
            // Tampilkan pesan jika tidak ada visitor
            ? const Center(
                child: Text(
                  'Tidak ada pengunjung baru',
                  style: TextStyle(fontSize: 18),
                ),
              )
            // Tampilkan list visitor
            : ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: visitors.length,
                itemBuilder: (c, i) => VisitorCardHome(
                  visitor: visitors[i],
                  // Tap card untuk buka detail dialog
                  onTap: () => _openVisitorDetail(visitors[i]),
                ),
              ),
      ),
    );
  }
}
