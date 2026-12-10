import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/visitor_model.dart';
import '../services/api_service.dart';
import '../services/visitor_notification_tracker.dart';
import '../utils/constants.dart';
import 'data_screen.dart';
import 'home_content.dart';
import 'scan_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _selectedIndex = 1;
  final VisitorNotificationTracker _notificationTracker =
      VisitorNotificationTracker();
  Timer? _notificationTimer;
  bool _isPollingNotifications = false;
  bool _isForeground = true;
  String userPos = '';
  String userRole = 'utama';

  static const List<Widget> _pages = [
    HomeContent(),
    ScanScreen(),
    DataScreen(),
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

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: primaryColor,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Scan',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Data'),
        ],
      ),
    );
  }
}
