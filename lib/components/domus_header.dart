import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class DomusHeader extends StatelessWidget implements PreferredSizeWidget {
  const DomusHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(50);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      alignment: Alignment.center,
      child: Image.asset("assets/images/logo.png", height: 30),
    );
  }
}


