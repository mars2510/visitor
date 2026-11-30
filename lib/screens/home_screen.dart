/// =============================================================================
/// HOME_SCREEN.DART - Halaman Utama dengan Bottom Navigation
/// =============================================================================
///
/// FUNGSI:
/// - Container utama yang menampung 3 halaman dalam bottom navigation:
///   1. Home (HomeContent) - Daftar pengunjung yang perlu diproses
///   2. Scan (ScanScreen) - Scanner barcode untuk validasi
///   3. Data (DataScreen) - Semua data pengunjung hari ini dengan filter
///
/// STRUKTUR:
/// - StatefulWidget dengan index untuk track halaman aktif
/// - BottomNavigationBar untuk navigasi antar halaman
/// - Default dibuka di halaman Scan (index = 1)
///
/// HALAMAN:
/// - Index 0: HomeContent - Tampilkan visitor yang belum diproses
/// - Index 1: ScanScreen - Scanner barcode + popup detail
/// - Index 2: DataScreen - Data lengkap dengan filter & search
///
/// =============================================================================
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/visitor_model.dart';
import '../services/api_service.dart';
import '../services/visitor_notification_tracker.dart';
import 'scan_screen.dart';
import 'data_screen.dart';
import 'home_content.dart';
import '../utils/constants.dart';

// =============================================================================
// WIDGET UTAMA - HomeScreen (Container Bottom Navigation)
// =============================================================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // ---------------------------------------------------------------------------
  // STATE
  // ---------------------------------------------------------------------------
  // Index halaman aktif (0=Home, 1=Scan, 2=Data)
  // Default = 1 (Scan) karena ini halaman utama untuk operator
  int _selectedIndex = 1;
  final VisitorNotificationTracker _notificationTracker =
      VisitorNotificationTracker();
  Timer? _notificationTimer;
  bool _isPollingNotifications = false;
  bool _isForeground = true;
  String userPos = '';
  String userRole = 'utama';

  // ---------------------------------------------------------------------------
  // DAFTAR HALAMAN
  // Static const karena tidak berubah-ubah
  // ---------------------------------------------------------------------------
  static const List<Widget> _pages = [
    HomeContent(), // Daftar visitor yang perlu diproses oleh pos ini
    ScanScreen(), // Scanner barcode untuk validasi visitor
    DataScreen(), // Semua data pengunjung dengan filter & search
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeVisitorNotifications();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
    if (_isForeground) _pollForNewVisitors();
  }

  Future<void> _initializeVisitorNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    userPos = prefs.getString('user_pos') ?? '1';
    userRole = prefs.getString('user_role') ?? 'utama';
    await _pollForNewVisitors();
    _notificationTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _pollForNewVisitors(),
    );
  }

  Future<void> _pollForNewVisitors() async {
    if (!_isForeground || _isPollingNotifications || !mounted) return;
    _isPollingNotifications = true;
    try {
      await getPosMap();
      final rawVisitors = await ApiService.getTodayVisitors();
      final visitors = rawVisitors
          .whereType<Map>()
          .map(
            (visitor) =>
                VisitorModel.fromJson(Map<String, dynamic>.from(visitor)),
          )
          .toList();

      final newVisitors = _notificationTracker.findNewVisitors(
        visitors: visitors,
        userRole: userRole,
        userPos: userPos,
        posName: getPosName(userPos),
      );
      if (newVisitors.isEmpty || !mounted) return;

      final title = userRole == 'utama'
          ? 'Pengunjung baru'
          : 'Pengunjung siap menuju pos';
      final message = newVisitors.length == 1
          ? newVisitors.first.displayName
          : '${newVisitors.length} pengunjung baru menunggu diproses';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('$title: $message'),
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: 'LIHAT',
              onPressed: () {
                if (mounted) setState(() => _selectedIndex = 0);
              },
            ),
          ),
        );
    } catch (error) {
      debugPrint('Gagal memeriksa pengunjung baru: $error');
    } finally {
      _isPollingNotifications = false;
    }
  }

  // ---------------------------------------------------------------------------
  // HANDLER: Ganti halaman saat tab di-tap
  // ---------------------------------------------------------------------------
  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  // ---------------------------------------------------------------------------
  // BUILD UI
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Body menampilkan halaman sesuai index yang dipilih
      body: _pages[_selectedIndex],

      // Bottom Navigation Bar
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: primaryColor, // Warna tab aktif dari constants.dart
        items: const [
          // Tab Home - Daftar visitor yang perlu diproses
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          // Tab Scan - Scanner barcode
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Scan',
          ),
          // Tab Data - Semua data pengunjung
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Data'),
        ],
      ),
    );
  }
}
