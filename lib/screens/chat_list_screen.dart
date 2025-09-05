import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/models/chat.dart';
import 'login_screen.dart';
import 'chat_screen.dart';
import '../utils/app_colors.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late Future<List<Chat>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = _fetchUsers();
  }

  Future<List<Chat>> _fetchUsers() async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final authToken = apiService.getAuthToken();

    if (authToken == null && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
      return [];
    }

    try {
      return await apiService.fetchChats();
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
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: Container(
          color: AppColors.background,
          alignment: Alignment.center,
          child: Image.asset(
            "assets/images/logo.png",
            height: 30,
          ),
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
                Icon(Icons.add, color: const Color.fromARGB(255, 255, 255, 255), size: 24),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.searchBackground, // fundo F7F7FC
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
                } else if (snapshot.hasData) {
                  final users = snapshot.data!;
                  if (users.isEmpty) {
                    return Center(
                      child: Text(
                        "Nenhum contato encontrado.",
                        style: TextStyle(color: AppColors.onBackground),
                      ),
                    );
                  }

                  return ListView.separated(
                    itemCount: users.length,
                    separatorBuilder: (_, __) => const Divider(
                      color: Colors.grey,
                      indent: 70,
                    ),
                    itemBuilder: (context, index) {
                      final user = users[index];
                      String status = index == 1 ? "Online" : "Visto por último ontem";

                      return ListTile(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(chatUser: user),
                            ),
                          );
                        },
                        leading: const CircleAvatar(
                          backgroundImage: AssetImage("assets/avatar.png"),
                          radius: 22,
                          backgroundColor: AppColors.icon,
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
      bottomNavigationBar: Material(
        color: AppColors.footerBackground,
        child: SizedBox(
          height: 50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              InkWell(
                onTap: () {},
                child: Icon(Icons.person, color: AppColors.icon, size: 24),
              ),
              InkWell(
                onTap: () {},
                child: Icon(Icons.chat_bubble_outline, color: AppColors.icon, size: 24),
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
                  const PopupMenuItem(
                    value: 'logout',
                    child: Text('Sair'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
