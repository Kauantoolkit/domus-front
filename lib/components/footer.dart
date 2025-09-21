import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/tela_login.dart';
import '../screens/tela_editar_perfil.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';

class Footer extends StatelessWidget {
  final int currentIndex;
  final Function(int)? onTap;

  const Footer({
    super.key,
    this.currentIndex = -1,
    this.onTap,
  });

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _openEditProfile(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    final userId = prefs.getString('user_id') ?? '';
    final userName = prefs.getString('user_name') ?? '';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UpdateUserScreen(
          apiService: ApiService()..setAuthData(token, userId, userName),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.footerBackground,
      child: SizedBox(
        height: 50,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            InkWell(
              onTap: () => _openEditProfile(context),
              child: Icon(
                Icons.person,
                color: currentIndex == 0
                    ? AppColors.highlightBlue
                    : AppColors.icon,
                size: 24,
              ),
            ),
            Icon(
              Icons.chat_bubble_outline,
              color: currentIndex == 1
                  ? AppColors.highlightBlue
                  : AppColors.icon,
              size: 24,
            ),
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_horiz,
                color: currentIndex == 2
                    ? AppColors.highlightBlue
                    : AppColors.icon,
                size: 24,
              ),
              padding: EdgeInsets.zero,
              onSelected: (value) {
                if (value == 'logout') {
                  _logout(context);
                }
              },
              offset: const Offset(0, -40),
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'logout', child: Text('Sair')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
