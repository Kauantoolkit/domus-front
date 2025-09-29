import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String? title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showLogo;
  final double height;

  const AppHeader({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.showLogo = true,
    this.height = 50.0,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      automaticallyImplyLeading: false,
      leading: leading,
      title: showLogo
          ? Center(
              child: Image.asset(
                "assets/images/logo.png",
                height: 30,
                fit: BoxFit.contain,
              ),
            )
          : title != null
              ? Text(
                  title!,
                  style: TextStyle(
                    color: AppColors.onBackground,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                )
              : null,
      centerTitle: showLogo,
      actions: actions,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height);
}

/// Header customizado para telas que precisam de logo centralizado
class LogoHeader extends StatelessWidget implements PreferredSizeWidget {
  final List<Widget>? actions;
  final Widget? leading;
  final double height;

  const LogoHeader({
    super.key,
    this.actions,
    this.leading,
    this.height = 50.0,
  });

  @override
  Widget build(BuildContext context) {
    return PreferredSize(
      preferredSize: Size.fromHeight(height),
      child: Container(
        color: AppColors.background,
        alignment: Alignment.center,
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const Spacer(),
            ],
            Image.asset(
              "assets/images/logo.png",
              height: 30,
              fit: BoxFit.contain,
            ),
            if (actions != null) ...[
              const Spacer(),
              ...actions!,
            ],
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height);
}
