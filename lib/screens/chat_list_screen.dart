import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/models/chat.dart';
import 'login_screen.dart';
import 'chat_screen.dart' hide ConnectionState; // <-- A correção está aqui

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  // O Future que armazena o resultado da busca por usuários
  late Future<List<Chat>> _usersFuture;

  @override
  void initState() {
    super.initState();
    // Inicia a busca por usuários quando a tela é criada
    _usersFuture = _fetchUsers();
  }

  // Método assíncrono para buscar os usuários
  Future<List<Chat>> _fetchUsers() async {
    // Acessa o ApiService através do Provider
    final apiService = Provider.of<ApiService>(context, listen: false);
    final authToken = apiService.getAuthToken();

    // Se o token de autenticação não existir, navega para a tela de login
    if (authToken == null && mounted) {
      // Usamos pushReplacement para que o usuário não possa voltar para esta tela
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
      // Retornamos uma lista vazia para o Future, para evitar erros no FutureBuilder
      return Future.value([]);
    }

    try {
      // Tenta buscar a lista de chats
      return await apiService.fetchChats();
    } catch (e) {
      // Se houver um erro de autenticação (código 403), redireciona para a tela de login
      if (e.toString().contains('403') && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
        // Retorna uma lista vazia para o Future
        return Future.value([]);
      }

      // Se for outro tipo de erro, o relança para que o FutureBuilder possa tratá-lo
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conversas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              // ✅ CORREÇÃO: Limpa todos os dados de autenticação (token, userId e userName) e navega para a tela de login
              Provider.of<ApiService>(
                context,
                listen: false,
              ).setAuthData(null, null, null);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Chat>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          // Exibe um indicador de progresso enquanto os dados estão sendo carregados
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // Exibe uma mensagem de erro se o Future falhar
          else if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Ocorreu um erro: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        // Permite ao usuário tentar novamente
                        setState(() {
                          _usersFuture = _fetchUsers();
                        });
                      },
                      child: const Text('Tentar novamente'),
                    ),
                  ],
                ),
              ),
            );
          }
          // Exibe a lista de usuários se o Future retornar dados
          else if (snapshot.hasData) {
            final users = snapshot.data!;
            if (users.isEmpty) {
              return const Center(child: Text('Nenhum contato encontrado.'));
            }
            return ListView.builder(
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index];
                return ListTile(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ChatScreen(chatUser: user),
                      ),
                    );
                  },
                  // ✅ LINHA CORRIGIDA
                  title: Text(user.otherUser.nome),
                );
              },
            );
          }
          // Caso padrão para exibir uma mensagem se não houver dados
          else {
            return const Center(child: Text('Nenhum contato encontrado.'));
          }
        },
      ),
    );
  }
}
