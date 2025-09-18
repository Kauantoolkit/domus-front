import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../models/user.dart';
import 'tela_login.dart';
import '../components/domus_header.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  late Future<List<User>> _contactsFuture;

  @override
  void initState() {
    super.initState();
    _contactsFuture = _fetchContacts();
  }

  Future<List<User>> _fetchContacts() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final authToken = apiService.getAuthToken();

    if (authToken == null && mounted) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return [];
    }

    try {
      // aqui você decide: fetchUsers() ou fetchContacts()
      return await apiService.fetchUsers();
    } catch (e) {
      if (e.toString().contains('403') && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
        return [];
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const DomusHeader(),
      body: FutureBuilder<List<User>>(
        future: _contactsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('Nenhum contato encontrado'));
          }

          final contacts = snapshot.data!;

          return ListView.builder(
            itemCount: contacts.length,
            itemBuilder: (context, index) {
              final user = contacts[index];
              return ListTile(
                title: Text(user.nome),
                subtitle: Text(user.email ?? ''),
                onTap: () {
                  // aqui você pode abrir uma nova conversa
                  // ou redirecionar para tela de chat
                },
              );
            },
          );
        },
      ),
    );
  }
}
