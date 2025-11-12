import 'package:flutter/material.dart';
import '../utils/app_colors.dart';

class Header extends StatelessWidget implements PreferredSizeWidget {
  final HeaderType type;
  final VoidCallback? onBackPressed;
  final Widget? avatar;
  final double height;
  final Color? backgroundColor;
  final Color? decorationColor;

  const Header({
    super.key,
    this.type = HeaderType.simple,
    this.onBackPressed,
    this.avatar,
    this.height = 50,
    this.backgroundColor,
    this.decorationColor,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.background,
      ),
      child: SafeArea(
        child: _buildHeaderContent(context),
      ),
    );
  }

  Widget _buildHeaderContent(BuildContext context) {
    switch (type) {
      case HeaderType.simple:
        return _buildSimpleHeader();
      case HeaderType.withBackButton:
        return _buildHeaderWithBackButton(context);
      case HeaderType.withAvatar:
        return _buildHeaderWithAvatar(context);
      case HeaderType.appBar:
        return _buildAppBarHeader();
    }
  }

  // Para tela_listar_conversas e tela_adicionar_contato
  Widget _buildSimpleHeader() {
    return Container(
      alignment: Alignment.center,
      child: Image.asset(
        "assets/images/logo.png",
        height: 30,
      ),
    );
  }

  // Para tela_conversa (com botão voltar + avatar + logo)
  Widget _buildHeaderWithAvatar(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: AppColors.inputLabel,
            size: 18,
          ),
          onPressed: onBackPressed ?? () => Navigator.pop(context),
        ),
        if (avatar != null) avatar!,
        const Spacer(),
        Image.asset('assets/images/logo.png', height: 36),
        const Spacer(flex: 2),
      ],
    );
  }

  // Para tela_conversa (versão alternativa)
  Widget _buildHeaderWithBackButton(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(
            Icons.arrow_back_ios,
            color: AppColors.inputLabel,
            size: 18,
          ),
          onPressed: onBackPressed ?? () => Navigator.pop(context),
        ),
        const Spacer(),
        Image.asset('assets/images/logo.png', height: 30),
        const Spacer(),
        const SizedBox(width: 48),
      ],
    );
  }

  // Para tela_editar_perfil (AppBar padrão)
  Widget _buildAppBarHeader() {
    return Container(
      alignment: Alignment.center,
      child: Image.asset("assets/images/logo.png", height: 30),
    );
  }
}

enum HeaderType {
  simple,        // Logo centralizado simples
  withBackButton, // Logo + botão voltar
  withAvatar,    // Logo + botão voltar + avatar (tela_conversa)
  appBar,        // Para AppBar padrão (tela_editar_perfil)
}
