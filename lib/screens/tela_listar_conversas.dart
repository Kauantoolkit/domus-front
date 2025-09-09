// Imports necessários
import 'package:flutter/material.dart'; // Widgets do Flutter
import 'package:provider/provider.dart'; // Gerenciamento de estado
import 'package:my_new_app/services/api_service.dart'; // Serviço que chama a API
import 'package:my_new_app/models/chat.dart'; // Modelo Chat
import 'tela_login.dart'; // Tela de Login
import 'tela_conversa.dart'; // Tela de Conversa
import '../utils/app_colors.dart'; // Paleta de cores customizadas
import 'tela_editar_perfil.dart';
import '../models/user.dart';

// Tela de lista de conversas (stateful porque precisa carregar dados da API)
class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  // Future que vai armazenar a lista de conversas vindas da API
  late Future<List<Chat>> _usersFuture;

  @override
  void initState() {
    super.initState();
    // Ao abrir a tela, já busca as conversas
    _usersFuture = _fetchUsers();
  }

  // Busca conversas do backend
  Future<List<Chat>> _fetchUsers() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final authToken = apiService.getAuthToken();

    // Se não houver token, redireciona para login
    if (authToken == null && mounted) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return [];
    }

    try {
      // Faz requisição para buscar as conversas
      final chats = await apiService.fetchChats();

      // DEBUG: print de cada user retornado
      for (var chat in chats) {
        print(
          '[DEBUG] ChatId: ${chat.id}, User: ${chat.otherUser.nome}, URL Foto: ${chat.otherUser.urlFotoPerfil}',
        );
      }

      return chats;
    } catch (e) {
      // Se a API retornar 403, força logout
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
      backgroundColor: AppColors.background, // cor de fundo da tela
      // AppBar customizada com logo centralizado
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: Container(
          color: AppColors.background,
          alignment: Alignment.center,
          child: Image.asset("assets/images/logo.png", height: 30),
        ),
      ),

      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabeçalho "Conversas" + ícone "+"
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Conversas",
                  style: TextStyle(
                    color: AppColors.onBackground,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Icon(Icons.add, color: Colors.white, size: 24),
              ],
            ),
          ),

          // Campo de pesquisa
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.searchBackground,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const TextField(
                decoration: InputDecoration(
                  hintText: "Search",
                  hintStyle: TextStyle(color: Colors.grey),
                  border: InputBorder.none,
                  prefixIcon: Icon(Icons.search, color: Colors.grey),
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // FutureBuilder para lidar com estados da requisição (loading, erro, sucesso)
          Expanded(
            child: FutureBuilder<List<Chat>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  // Enquanto carrega
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  // Se ocorreu erro
                  return Center(
                    child: Text(
                      "Erro: ${snapshot.error}",
                      style: TextStyle(color: AppColors.onBackground),
                    ),
                  );
                } else if (snapshot.hasData) {
                  final users = snapshot.data!;
                  if (users.isEmpty) {
                    // Se não tem conversas
                    return Center(
                      child: Text(
                        "Nenhum contato encontrado.",
                        style: TextStyle(color: AppColors.onBackground),
                      ),
                    );
                  }

                  // Lista de conversas
                  return ListView.separated(
                    itemCount: users.length,
                    separatorBuilder: (_, __) =>
                        const Divider(color: Colors.grey, indent: 70),
                    itemBuilder: (context, index) {
                      final user = users[index];
                      String status = index == 1
                          ? "Online"
                          : "Visto por último ontem";

                      // DEBUG: print do URL da imagem ao renderizar
                      print(
                        '[DEBUG] Renderizando CircleAvatar para ${user.otherUser.nome} - URL: ${user.otherUser.urlFotoPerfil}',
                      );

                      return ListTile(
                        onTap: () {
                          // Abre a tela de chat ao clicar
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(chatUser: user),
                            ),
                          );
                        },
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: AppColors.icon,
                          backgroundImage:
                              user.otherUser.urlFotoPerfil != null &&
                                  user.otherUser.urlFotoPerfil!.isNotEmpty
                              ? NetworkImage(user.otherUser.urlFotoPerfil!)
                              : null,
                          child:
                              user.otherUser.urlFotoPerfil == null ||
                                  user.otherUser.urlFotoPerfil!.isEmpty
                              ? Image.asset("assets/avatar.png")
                              : null,
                        ),

                        title: Text(
                          user.otherUser.nome,
                          style: TextStyle(
                            color: AppColors.onBackground,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          status,
                          style: TextStyle(
                            color: AppColors.onBackground.withOpacity(0.7),
                          ),
                        ),
                      );
                    },
                  );
                } else {
                  // Caso não haja dados
                  return Center(
                    child: Text(
                      "Nenhum contato encontrado.",
                      style: TextStyle(color: AppColors.onBackground),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),

      // Barra inferior de navegação
      bottomNavigationBar: Material(
        color: AppColors.footerBackground,
        child: SizedBox(
          height: 50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Botão Perfil
              InkWell(
                onTap: () async {
                  final apiService = Provider.of<ApiService>(
                    context,
                    listen: false,
                  );

                  final userId = apiService.getUserId();
                  if (userId != null) {
                    try {
                      // Buscar usuário completo da API
                      final user = await apiService.fetchCurrentUser();

                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              UpdateUserScreen(apiService: apiService),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Erro ao carregar perfil: $e')),
                      );
                    }
                  }
                },
                child: Icon(Icons.person, color: AppColors.icon, size: 24),
              ),

              // Botão Conversas
              InkWell(
                onTap: () {},
                child: Icon(
                  Icons.chat_bubble_outline,
                  color: AppColors.icon,
                  size: 24,
                ),
              ),
              // Menu com opção de logout
              PopupMenuButton<String>(
                icon: Icon(Icons.more_horiz, color: AppColors.icon, size: 24),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onSelected: (value) {
                  if (value == 'logout') {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    );
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'logout', child: Text('Sair')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
