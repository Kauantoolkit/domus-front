import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/tela_login.dart';
import '../screens/tela_editar_perfil.dart';
import '../screens/tela_listar_conversas.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';
import 'package:provider/provider.dart';

class Footer extends StatelessWidget {
  final int currentIndex;
  final Function(int)? onTap;

  const Footer({super.key, this.currentIndex = -1, this.onTap});

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    
    if (context.mounted) {
    Navigator.of(context).pushAndRemoveUntil(
     MaterialPageRoute(builder: (_) => const LoginScreen()),
    (Route<dynamic> route) => false, 
     );
    }
  }

  void _openEditProfile(BuildContext context) {
    final apiService = Provider.of<ApiService>(context, listen: false);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UpdateUserScreen(apiService: apiService),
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
              onTap: currentIndex == 0 ? null : () => _openEditProfile(context),
              child: Icon(
                Icons.person,
                color: currentIndex == 0
                    ? AppColors.highlightBlue
                    : AppColors.icon,
                size: 24,
              ),
            ),
            InkWell(
              onTap: currentIndex == 1
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChatListScreen(),
                        ),
                      );
                    },
              child: Icon(
                Icons.chat_bubble_outline,
                color: currentIndex == 1
                    ? AppColors.highlightBlue
                    : AppColors.icon,
                size: 24,
              ),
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
