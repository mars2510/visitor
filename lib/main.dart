import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const VisitorTrackerApp());
}

class VisitorTrackerApp extends StatelessWidget {
  const VisitorTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Visitor Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),
        useMaterial3: true,
        fontFamily: 'Calibri',
      ),
      home: const CheckLogin(),
    );
  }
}

class CheckLogin extends StatefulWidget {
  const CheckLogin({super.key});

  @override
  State<CheckLogin> createState() => _CheckLoginState();
}

class _CheckLoginState extends State<CheckLogin> {
  bool? loggedIn;

  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  Future<void> _checkLogin() async {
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

    if (mounted) {
      setState(() => loggedIn = isLoggedIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Tunggu sampai status sesi yang tersimpan selesai diperiksa.
    if (loggedIn == null) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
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

    if (loggedIn == true) {
      return const HomeScreen();
    }

    return const LoginScreen();
  }
}
