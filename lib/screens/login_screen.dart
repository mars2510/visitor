/// =============================================================================
/// LOGIN_SCREEN.DART - Halaman Login untuk User
/// =============================================================================
///
/// FUNGSI:
/// - Menampilkan form login (username & password)
/// - Memvalidasi kredensial ke API FastAPI web
/// - Menyimpan data user ke SharedPreferences setelah login berhasil
/// - Mengarahkan ke HomeScreen setelah login sukses
///
/// DATA YANG DISIMPAN DI SHAREDPREFERENCES:
/// - user_pos: ID pos security dari akun PostgreSQL
/// - user_role: Klasifikasi pos utama atau pos tujuan
/// - isLoggedIn: Status login (true/false)
///
/// ENDPOINT API:
/// - POST /api/v1/auth/login dan GET /api/v1/auth/me
///
/// [CATATAN UNTUK PYTHON]
/// - Bagian http.post bisa diganti dengan requests.post()
/// - SharedPreferences bisa diganti dengan local storage atau session
///
/// =============================================================================
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import 'home_screen.dart';

// =============================================================================
// WIDGET UTAMA - LoginScreen
// =============================================================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // ---------------------------------------------------------------------------
  // CONTROLLER & STATE
  // ---------------------------------------------------------------------------
  final userCtrl = TextEditingController(); // Input username
  final passCtrl = TextEditingController(); // Input password
  String error = ''; // Pesan error untuk ditampilkan
  bool loading = false; // Status loading saat proses login
  bool _obscureText = true; // Sandi awal disembunyikan
  late final Future<PackageInfo> _packageInfo;

  @override
  void initState() {
    super.initState();
    _packageInfo = PackageInfo.fromPlatform();
  }

  // ---------------------------------------------------------------------------
  // FUNGSI: Proses Login
  // ---------------------------------------------------------------------------
  Future<void> _login() async {
    final username = userCtrl.text.trim();
    final password = passCtrl.text;

    // Validasi input tidak kosong
    if (username.isEmpty || password.isEmpty) {
      setState(() => error = 'Isi username & password');
      return;
    }

    setState(() {
      loading = true;
      error = '';
    });

    // -------------------------------------------------------------------------
    // Login ke API web dan ambil penugasan pos dari profil akun.
    // -------------------------------------------------------------------------
    try {
      final tokenResponse = await ApiService.login(
        username: username,
        password: password,
      );
      if (tokenResponse['access_token'] == null) {
        setState(
          () => error = tokenResponse['message']?.toString() ?? 'Login gagal',
        );
        return;
      }

      final token = tokenResponse['access_token'].toString();
      final user = await ApiService.getCurrentUser(token);
      final posId = user['id_pos'];
      if (posId == null) {
        setState(() => error = 'Akun security belum ditautkan ke pos.');
        return;
      }

      final posMap = await ApiService.getPosList();
      final prefs = await SharedPreferences.getInstance();
      if (posMap != null && posMap.isNotEmpty) {
        await prefs.setString('pos_map', jsonEncode(posMap));
      }
      await prefs.setString('access_token', token);
      await prefs.setString('user_pos', posId.toString());
      await prefs.setString(
        'user_role',
        user['is_pos_utama'] == true ? 'utama' : 'tujuan',
      );
      await prefs.setBool('isLoggedIn', true);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (exception) {
      if (mounted) setState(() => error = 'Gagal login: $exception');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  // ---------------------------------------------------------------------------
  // BUILD UI - Tampilan Form Login
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Background menggunakan primaryColor dari constants.dart
      backgroundColor: primaryColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Card(
              margin: const EdgeInsets.all(32),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Judul halaman
                    const Text(
                      'LOGIN POS',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Input Username
                    TextField(
                      controller: userCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        filled: true,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Input Password (obscured)
                    TextField(
                      controller: passCtrl,
                      obscureText: _obscureText,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        filled: true,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureText
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: Colors.grey,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureText = !_obscureText;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Tampilkan pesan error jika ada
                    if (error.isNotEmpty)
                      Text(error, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 20),

                    // Tombol Login
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: loading ? null : _login,
                        child: loading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                'LOGIN',
                                style: TextStyle(fontSize: 18),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            FutureBuilder<PackageInfo>(
              future: _packageInfo,
              builder: (context, snapshot) {
                final version = snapshot.data?.version;
                return Text(
                  snapshot.hasError
                      ? 'Versi aplikasi tidak tersedia'
                      : version == null
                      ? 'Memuat versi aplikasi...'
                      : 'Versi aplikasi $version',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
