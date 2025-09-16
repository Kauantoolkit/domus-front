// Imports necessários
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/models/chat.dart';
import 'tela_login.dart';
import 'tela_conversa.dart';
import '../utils/app_colors.dart';
import 'tela_editar_perfil.dart';
import '../models/user.dart';
import './contact/tela_adicionar_contato.dart';

// Tela de lista de conversas (stateful porque precisa carregar dados da API)
class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late Future<List<Chat>> _usersFuture;
  List<Chat> _allUsers = [];
  List<Chat> _filteredUsers = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  void _loadChats() {
    setState(() {
      _usersFuture = _fetchUsers();
      _searchController.addListener(_filterUsers);
    });
  }

  Future<List<Chat>> _fetchUsers() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final authToken = apiService.getAuthToken();

    if (authToken == null && mounted) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return [];
    }

    try {
      final users = await apiService.fetchChats();
      _allUsers = users;
      _filteredUsers = users;
      return users;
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

  void _filterUsers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredUsers = _allUsers
          .where((user) => user.otherUser.nome.toLowerCase().contains(query))
          .toList();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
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
                Consumer<ApiService>(
                  builder: (context, apiService, child) {
                    return MouseRegion(
                      cursor: SystemMouseCursors.click,
                      onEnter: (_) => setState(() => _isHovered = true),
                      onExit: (_) => setState(() => _isHovered = false),
                      child: GestureDetector(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddContact(),
                            ),
                          );
                          _loadChats();
                        },
                        child: Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _isHovered
                                ? Colors.white.withOpacity(0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.add, color: Colors.white, size: 24),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.searchBackground,
                borderRadius: BorderRadius.circular(6),
              ),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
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
          Expanded(
            child: FutureBuilder<List<Chat>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      "Erro: ${snapshot.error}",
                      style: TextStyle(color: AppColors.onBackground),
                    ),
                  );
                } else if (_filteredUsers.isEmpty) {
                  return Center(
                    child: Text(
                      "Nenhum contato encontrado.",
                      style: TextStyle(color: AppColors.onBackground),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: _filteredUsers.length,
                  separatorBuilder: (_, __) =>
                      const Divider(color: Colors.grey, indent: 70),
                  itemBuilder: (context, index) {
                    final user = _filteredUsers[index];
                    String status = index == 1
                        ? "Online"
                        : "Visto por último ontem";

                    return ListTile(
                      onTap: () {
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
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: AppColors.footerBackground,
        child: SizedBox(
          height: 50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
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
              InkWell(
                onTap: () {},
                child: Icon(
                  Icons.chat_bubble_outline,
                  color: AppColors.icon,
                  size: 24,
                ),
              ),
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
