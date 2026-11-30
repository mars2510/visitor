// ==================================================
// FILE UTAMA APLIKASI — TITIK MASUK FLUTTER
// Fungsi:
// 1. Jalankan aplikasi
// 2. Atur tema global
// 3. Cek status login otomatis (pakai SharedPreferences)
// 4. Arahkan ke Login atau langsung ke Home
// ==================================================

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

// Halaman login & home
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'services/api_service.dart';

// Warna utama aplikasi (biru indigo, bisa diganti di constants.dart)
import 'utils/constants.dart';

// Untuk simpan status login di HP (biar tidak login ulang setiap buka app)
import 'package:shared_preferences/shared_preferences.dart';

// ==================================================
// 1. JALANKAN APLIKASI
// ==================================================
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Inisialisasi locale Indonesia untuk format tanggal
  await initializeDateFormatting('id_ID', null);
  // Jalankan app utama; `CheckLogin` akan melakukan pengecekan SharedPreferences
  runApp(const VisitorTrackerApp());
}

// ==================================================
// 2. ROOT WIDGET — NAMA & TEMA APLIKASI
// ==================================================
class VisitorTrackerApp extends StatelessWidget {
  const VisitorTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Nama aplikasi (muncul di task manager HP)
      title: 'Visitor Tracker',

      // Hilangkan banner "DEBUG" di pojok kanan atas
      debugShowCheckedModeBanner: false,

      // ==================================================
      // TEMA GLOBAL (warna, font, style tombol, dll)
      // ==================================================
      theme: ThemeData(
        // Warna utama dari constants.dart (primaryColor = indigo)
        colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),

        // Gunakan Material 3 (desain modern Google)
        useMaterial3: true,

        fontFamily: 'Calibri',
      ),

      // Halaman pertama yang dicek: apakah sudah login atau belum?
      home: const CheckLogin(),
    );
  }
}

// ==================================================
// 3. CEK STATUS LOGIN OTOMATIS
// Gunakan SharedPreferences → simpan di HP (tidak hilang saat app ditutup)
// ==================================================
class CheckLogin extends StatefulWidget {
  const CheckLogin({super.key});

  @override
  State<CheckLogin> createState() => _CheckLoginState();
}

class _CheckLoginState extends State<CheckLogin> {
  // null = sedang cek, true = sudah login, false = belum login
  bool? loggedIn;

  @override
  void initState() {
    super.initState();
    _checkLogin(); // Otomatis cek saat halaman ini dibuka
  }

  // ==================================================
  // FUNGSI: Cek apakah user sudah pernah login sebelumnya
  // ==================================================
  Future<void> _checkLogin() async {
    // Ambil instance SharedPreferences (penyimpanan lokal di HP)
    final prefs = await SharedPreferences.getInstance();

    var isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    final token = prefs.getString('access_token');
    if (isLoggedIn && token != null) {
      try {
        final user = await ApiService.getCurrentUser(token);
        isLoggedIn = user['id_pos'] != null;
        if (isLoggedIn) {
          await prefs.setString('user_pos', user['id_pos'].toString());
          await prefs.setString(
            'user_role',
            user['is_pos_utama'] == true ? 'utama' : 'tujuan',
          );
        }
      } catch (error) {
        debugPrint('Sesi mobile tidak valid: $error');
        isLoggedIn = false;
      }
    } else {
      isLoggedIn = false;
    }

    if (!isLoggedIn) {
      await prefs.setBool('isLoggedIn', false);
      await prefs.remove('access_token');
      await prefs.remove('user_pos');
      await prefs.remove('user_role');
    }

    // Update state → otomatis rebuild widget
    if (mounted) {
      setState(() {
        loggedIn = isLoggedIn;
      });
    }
  }

  // ==================================================
  // TAMPILAN: Loading → Login / Home
  // ==================================================
  @override
  Widget build(BuildContext context) {
    // Sedang cek login → tampilkan loading
    if (loggedIn == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Bisa ganti logo perusahaan di sini
              // Image.asset('assets/logo.png', width: 120),
              SizedBox(height: 30),
              CircularProgressIndicator(
                strokeWidth: 5,
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              ),
              SizedBox(height: 20),
              Text(
                'Memuat aplikasi...',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    // Sudah login → langsung ke Home (bottom navigation)
    if (loggedIn == true) {
      return const HomeScreen();
    }

    // Belum login → arahkan ke halaman Login
    return const LoginScreen();
  }
}
