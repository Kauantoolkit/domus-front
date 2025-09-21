import 'package:flutter/material.dart';
import 'package:my_new_app/screens/tela_login.dart';
import 'package:my_new_app/screens/tela_listar_conversas.dart';
import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/providers/user_provider.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => ApiService()),
        ChangeNotifierProvider(create: (context) => UserProvider()),
      ],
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
        final bool isLoggedIn = apiService.getAuthToken() != null;
        return MaterialApp(
          title: 'Flutter Chat Demo',
          theme: ThemeData(
            primarySwatch: Colors.blue,
            visualDensity: VisualDensity.adaptivePlatformDensity,
          ),
          home: isLoggedIn ? const ChatListScreen() : const LoginScreen(),
        );
      },
    );
  }
}
