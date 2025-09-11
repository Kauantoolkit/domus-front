import 'package:flutter/material.dart';
import 'package:my_new_app/screens/tela_login.dart';
import 'package:my_new_app/screens/tela_listar_conversas.dart';
import 'package:my_new_app/services/api_service.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => ApiService(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ApiService>(
      builder: (context, apiService, child) {
        // A tela inicial agora é determinada de forma reativa pela presença do token
        final bool isLoggedIn = apiService.getAuthToken() != null;
        return MaterialApp(
          title: 'Flutter Chat Demo',
          theme: ThemeData(
            primarySwatch: Colors.blue,
            visualDensity: VisualDensity.adaptivePlatformDensity,
          ),
          // O `home` muda automaticamente quando o token de autenticação é atualizado
          home: isLoggedIn ? const ChatListScreen() : const LoginScreen(),
        );
      },
    );
  }
}
