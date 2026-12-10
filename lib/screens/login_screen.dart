import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../utils/constants.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final userCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  String error = '';
  bool loading = false;
  bool _obscureText = true;
  late final Future<PackageInfo> _packageInfo;

  @override
  void initState() {
    super.initState();
    _packageInfo = PackageInfo.fromPlatform();
  }

  Future<void> _login() async {
    final username = userCtrl.text.trim();
    final password = passCtrl.text;

    if (username.isEmpty || password.isEmpty) {
      setState(() => error = 'Isi username & password');
      return;
    }

    setState(() {
      loading = true;
      error = '';
    });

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: Card(
                        margin: const EdgeInsets.all(32),
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'LOGIN POS',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              const SizedBox(height: 30),

                              TextField(
                                controller: userCtrl,
                                decoration: const InputDecoration(
                                  labelText: 'Username',
                                  filled: true,
                                ),
                              ),
                              const SizedBox(height: 12),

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

                              if (error.isNotEmpty)
                                Text(
                                  error,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              const SizedBox(height: 20),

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
                    ),
                  ),
                ),
              ),
            ),
            FutureBuilder<PackageInfo>(
              future: _packageInfo,
              builder: (context, snapshot) {
                final packageInfo = snapshot.data;
                final version = packageInfo?.version;
                final buildNumber = packageInfo?.buildNumber;
                return Text(
                  snapshot.hasError
                      ? 'Versi aplikasi tidak tersedia'
                      : version == null
                      ? 'Memuat versi aplikasi...'
                      : 'Versi aplikasi $version'
                            '${buildNumber?.isNotEmpty == true ? '+$buildNumber' : ''}',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    userCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }
}
