/// =============================================================================
/// DATA_SCREEN.DART - Halaman Data Pengunjung dengan Filter & Search
/// =============================================================================
///
/// FUNGSI:
/// - Menampilkan SEMUA pengunjung hari ini (kecuali status "masuk")
/// - Filter berdasarkan status: All, Area Komplek, Tujuan, Selesai, Tolak
/// - Search pengunjung berdasarkan nama atau nomor kendaraan
/// - Auto-refresh setiap 2 detik
///
/// FILTER CHIPS:
/// - All: Semua status (kecuali masuk)
/// - Area Komplek: STATUS_DALAM_KUNJUNGAN (sudah diterima pos utama)
/// - Tujuan: STATUS_DALAM_TUJUAN (sudah sampai di pos tujuan)
/// - Selesai: STATUS_SELESAI (sudah checkout)
/// - Tolak: STATUS_DATA_DITOLAK atau STATUS_TUJUAN_DITOLAK
///
/// FITUR:
/// - Filter chips dengan count (angka di bawah label)
/// - FAB untuk toggle search (hanya muncul di filter All)
/// - Search bar untuk filter nama/kendaraan
/// - Pos tujuan dapat menyelesaikan tujuan aktif secara manual dari detail.
///
/// AUTO-REFRESH:
/// - Timer 2 detik untuk update data real-time
/// - Berguna untuk monitoring live
///
/// =============================================================================
library;

// lib/screens/data_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../models/visitor_model.dart';
import '../widgets/visitor_card_home.dart';
import '../widgets/visitor_detail_dialog.dart';
import '../widgets/pos_account_menu.dart';
import '../utils/constants.dart';

// =============================================================================
// WIDGET UTAMA - DataScreen
// =============================================================================
class DataScreen extends StatefulWidget {
  const DataScreen({super.key});
  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  // ---------------------------------------------------------------------------
  // STATE
  // ---------------------------------------------------------------------------
  List<VisitorModel> allVisitors = []; // Semua visitor (sebelum filter)
  List<VisitorModel> filteredVisitors = []; // Visitor setelah filter
  bool loading = true;
  String selectedFilter =
      'all'; // Filter aktif: all, dalam_kunjungan, selesai, dalam_tujuan, ditolak
  Timer? _refreshTimer; // Timer untuk auto-refresh

  // State untuk search
  bool isSearching = false;
  String searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Count per status (ditampilkan di filter chips)
  int countDK = 0; // Dalam Kunjungan (Area Komplek)
  int countS = 0; // Selesai
  int countDT = 0; // Dalam Tujuan
  int countT = 0; // Ditolak (gabungan data_ditolak & tujuan_ditolak)

  // Flag untuk mencegah multiple concurrent loads
  bool _isLoadingData = false;
  String userPos = '';

  // ---------------------------------------------------------------------------
  // LIFECYCLE
  // ---------------------------------------------------------------------------
  @override
  void initState() {
    super.initState();
    _loadData();
    // Setup auto-refresh setiap 5 detik (lebih ringan dari 2 detik)
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _loadData(),
    );
  }

  @override
  void dispose() {
    // Pastikan cancel timer saat widget di-dispose
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // FUNGSI: Load Data Pengunjung dari API
  // ---------------------------------------------------------------------------
  Future<void> _loadData() async {
    // Cegah multiple concurrent loads
    if (_isLoadingData) return;
    _isLoadingData = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      await getPosMap();
      final loadedUserPos = prefs.getString('user_pos') ?? '';
      if (mounted && userPos != loadedUserPos) {
        setState(() => userPos = loadedUserPos);
      }
      final raw = await ApiService.getTodayVisitors();
      List<VisitorModel> list = [];

      // Reset counts
      int dk = 0, s = 0, dt = 0, t = 0;

      // Filter dulu visitor yang valid (bukan status masuk)
      List<VisitorModel> validVisitors = [];
      for (var json in raw) {
        final v = VisitorModel.fromJson(json);
        if (v.status != STATUS_MASUK) {
          validVisitors.add(v);
        }
      }

      // Hitung count per status
      for (var v in validVisitors) {
        list.add(v);
        if (v.status == STATUS_DALAM_KUNJUNGAN) {
          dk++;
        } else if (v.status == STATUS_SELESAI) {
          s++;
        } else if (v.status == STATUS_DALAM_TUJUAN) {
          dt++;
        } else if (v.status == STATUS_DATA_DITOLAK ||
            v.status == STATUS_TUJUAN_DITOLAK) {
          t++;
        }
      }

      if (mounted) {
        setState(() {
          allVisitors = list;
          countDK = dk;
          countS = s;
          countDT = dt;
          countT = t;
          _applyFilter(); // Apply filter setelah data di-load
          loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data pengunjung: $error')),
        );
      }
    } finally {
      _isLoadingData = false;
    }
  }

  // ---------------------------------------------------------------------------
  // FUNGSI: Apply Filter ke Data
  // Filter berdasarkan selectedFilter dan searchQuery
  // ---------------------------------------------------------------------------
  void _applyFilter() {
    List<VisitorModel> result;

    // Filter berdasarkan status
    if (selectedFilter == 'all') {
      result = List.from(allVisitors);
    } else if (selectedFilter == 'dalam_kunjungan') {
      result = allVisitors
          .where((v) => v.status == STATUS_DALAM_KUNJUNGAN)
          .toList();
    } else if (selectedFilter == 'selesai') {
      result = allVisitors.where((v) => v.status == STATUS_SELESAI).toList();
    } else if (selectedFilter == 'dalam_tujuan') {
      result = allVisitors
          .where((v) => v.status == STATUS_DALAM_TUJUAN)
          .toList();
    } else if (selectedFilter == 'ditolak') {
      // Gabungkan status ditolak (data_ditolak dan tujuan_ditolak)
      result = allVisitors
          .where(
            (v) =>
                v.status == STATUS_DATA_DITOLAK ||
                v.status == STATUS_TUJUAN_DITOLAK,
          )
          .toList();
    } else {
      result = List.from(allVisitors);
    }

    // Apply search filter jika ada
    if (searchQuery.isNotEmpty) {
      final query = searchQuery.toLowerCase();
      result = result.where((v) {
        final nama = v.displayName.toLowerCase();
        final kendaraan = v.vehicleInfo.toLowerCase();
        return nama.contains(query) || kendaraan.contains(query);
      }).toList();
    }

    filteredVisitors = result;
  }

  // ---------------------------------------------------------------------------
  // FUNGSI: Set Filter Aktif
  // ---------------------------------------------------------------------------
  void _setFilter(String filter) {
    setState(() {
      selectedFilter = filter;
      // Reset search saat ganti filter (kecuali ke All)
      if (filter != 'all') {
        isSearching = false;
        searchQuery = '';
        _searchController.clear();
      }
      _applyFilter();
    });
  }

  // ---------------------------------------------------------------------------
  // FUNGSI: Handle Search Query Change
  // ---------------------------------------------------------------------------
  void _onSearchChanged(String value) {
    setState(() {
      searchQuery = value;
      _applyFilter();
    });
  }

  // ---------------------------------------------------------------------------
  // FUNGSI: Toggle Search Mode
  // ---------------------------------------------------------------------------
  void _toggleSearch() {
    setState(() {
      isSearching = !isSearching;
      if (!isSearching) {
        searchQuery = '';
        _searchController.clear();
        _applyFilter();
      }
    });
  }

  // ---------------------------------------------------------------------------
  // BUILD UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final today = DateFormat(
      'EEEE, dd MMMM yyyy',
      'id_ID',
    ).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Pengunjung'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [PosAccountMenu(posCode: userPos)],
      ),
      body: Column(
        children: [
          // Tanggal + Filter Chips dengan angka
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.grey[100],
            child: Column(
              children: [
                // Tanggal di pojok kanan atas
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    today,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Filter Chips dengan angka (urutan: All - Area Komplek - Tujuan - Selesai - Tolak)
                Row(
                  children: [
                    _buildFilterChipWithCount(
                      'All',
                      'all',
                      countDK + countS + countDT + countT,
                      primaryColor,
                    ),
                    const SizedBox(width: 6),
                    _buildFilterChipWithCount(
                      'Komplek',
                      'dalam_kunjungan',
                      countDK,
                      Colors.green,
                    ),
                    const SizedBox(width: 6),
                    _buildFilterChipWithCount(
                      'Tujuan',
                      'dalam_tujuan',
                      countDT,
                      Colors.orange,
                    ),
                    const SizedBox(width: 6),
                    _buildFilterChipWithCount(
                      'Selesai',
                      'selesai',
                      countS,
                      Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    _buildFilterChipWithCount(
                      'Tolak',
                      'ditolak',
                      countT,
                      Colors.red,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Search bar (hanya muncul saat isSearching dan filter = all)
          if (isSearching && selectedFilter == 'all')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.white,
              child: TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Cari nama atau nomor kendaraan...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _toggleSearch,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onChanged: _onSearchChanged,
              ),
            ),

          // List
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : filteredVisitors.isEmpty
                ? Center(
                    child: Text(
                      searchQuery.isNotEmpty
                          ? 'Tidak ditemukan'
                          : 'Tidak ada data',
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: filteredVisitors.length,
                      itemBuilder: (c, i) => VisitorCardHome(
                        visitor: filteredVisitors[i],
                        onTap: () => _showDetail(filteredVisitors[i]),
                      ),
                    ),
                  ),
          ),
        ],
      ),
      // FAB untuk search (hanya tampil saat filter = all dan tidak sedang searching)
      floatingActionButton: (selectedFilter == 'all' && !isSearching)
          ? FloatingActionButton(
              backgroundColor: primaryColor,
              onPressed: _toggleSearch,
              child: const Icon(Icons.search, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildFilterChipWithCount(
    String label,
    String value,
    int count,
    Color color,
  ) {
    final isSelected = selectedFilter == value;
    // Warna muda saat tidak dipilih, pekat saat dipilih
    final bgColor = isSelected ? color : color.withValues(alpha: 0.2);
    final textColor = isSelected ? Colors.white : color;
    final borderColor = color.withValues(alpha: 0.5);

    return Expanded(
      child: GestureDetector(
        onTap: () => _setFilter(value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? color : borderColor,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDetail(VisitorModel v) async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    final userRole = prefs.getString('user_role') ?? 'utama';
    userPos = prefs.getString('user_pos') ?? '';
    VisitorDetailDialog.show(
      context,
      v,
      userRole,
      userPos,
      onSuccess: () => _loadData(),
      fromDataPage: true,
    );
  }
}
