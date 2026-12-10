import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../models/visitor_model.dart';
import '../utils/constants.dart';
import '../widgets/visitor_card_home.dart';
import '../widgets/visitor_detail_dialog.dart';
import '../widgets/pos_account_menu.dart';

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  List<VisitorModel> visitors = [];
  bool loading = true;
  String userPos = '';
  String userRole = 'utama';

  @override
  void initState() {
    super.initState();
    _loadUserAndData();
  }

  Future<void> _loadUserAndData() async {
    final prefs = await SharedPreferences.getInstance();
    await getPosMap();
    userPos = prefs.getString('user_pos') ?? '';
    userRole = prefs.getString('user_role') ?? 'utama';
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => loading = true);
    await getPosMap();

    try {
      final raw = await ApiService.getTodayVisitors();
      final list = <VisitorModel>[];

      // Pos tujuan hanya melihat kunjungan berikutnya yang menunggu di posnya.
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
    String? anomalyError;
    if (userRole == 'utama' && visitor.status == STATUS_MASUK) {
      try {
        final anomalyData = await ApiService.getVisitorAnomaly(visitor.barcode);
        if (anomalyData != null) {
          anomaly = VisitorAnomaly.fromJson(anomalyData);
        }
      } catch (error) {
        anomalyError = 'Gagal memeriksa status anomali: $error';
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
    if (anomalyError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(anomalyError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengunjung Baru'),
        backgroundColor: primaryColor, // Warna dari constants.dart
        foregroundColor: Colors.white,
        actions: [PosAccountMenu(posCode: userPos)],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : visitors.isEmpty
            ? const Center(
                child: Text(
                  'Tidak ada pengunjung baru',
                  style: TextStyle(fontSize: 18),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: visitors.length,
                itemBuilder: (c, i) => VisitorCardHome(
                  visitor: visitors[i],
                  onTap: () => _openVisitorDetail(visitors[i]),
                ),
              ),
      ),
    );
  }
}
