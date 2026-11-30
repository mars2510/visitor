import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/login_screen.dart';
import '../utils/constants.dart';

class PosAccountMenu extends StatelessWidget {
  const PosAccountMenu({super.key, required this.posCode});

  final String posCode;

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', false);
    await prefs.remove('user_pos');
    await prefs.remove('user_role');
    await prefs.remove('access_token');

    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final posLabel = getPosTitleLabel(posCode);

    return PopupMenuButton<String>(
      tooltip: 'Akun pos',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      padding: EdgeInsets.zero,
      menuPadding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 0, maxWidth: 200),
      color: const Color(0xFFFFF1E5),
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shadowColor: Colors.black38,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onSelected: (value) {
        if (value == 'logout') _logout(context);
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'logout',
          height: 45,
          padding: EdgeInsets.symmetric(horizontal: 7),
          child: Row(
            children: [
              Icon(Icons.logout, color: Color(0xFFF20D18), size: 15),
              SizedBox(width: 4),
              Text(
                'Keluar',
                style: TextStyle(
                  color: Color(0xFFF20D18),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white, width: 1.5),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              posLabel.isEmpty ? 'Pos' : posLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
