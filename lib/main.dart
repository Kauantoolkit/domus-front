import 'package:flutter/material.dart';
import 'package:my_new_app/screens/tela_login.dart';
import 'package:my_new_app/screens/tela_listar_conversas.dart';
import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/providers/user_provider.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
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

Future<void> initializeDatabase() async {
  try {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, 'placeholder.db');
    
    await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS initialization(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at INTEGER
          )
        ''');
      },
    );
  } catch (e) {
    throw Exception('Erro na inicialização do database: $e');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ApiService>(
      builder: (context, apiService, child) {
        final bool isLoggedIn = apiService.getAuthToken() != null;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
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
