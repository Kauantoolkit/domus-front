import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class Footer extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const Footer({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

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
              onTap: () => onTap(0),
              child: Icon(
                Icons.person,
                color: currentIndex == 0 ? AppColors.highlightBlue : AppColors.icon,
                size: 24,
              ),
            ),
            InkWell(
              onTap: () => onTap(1),
              child: Icon(
                Icons.chat_bubble_outline,
                color: currentIndex == 1 ? AppColors.highlightBlue : AppColors.icon,
                size: 24,
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_horiz,
                color: currentIndex == 2 ? AppColors.highlightBlue : AppColors.icon,
                size: 24,
              ),
              padding: EdgeInsets.zero,
              onSelected: (value) => onTap(2),
              offset: const Offset(0, -40),
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'logout', child: Text('Sair')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
