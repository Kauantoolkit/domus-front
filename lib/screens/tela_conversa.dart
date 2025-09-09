// Arquivo: lib/screens/chat_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/utils/app_colors.dart';
import 'package:my_new_app/models/chat.dart';
import 'package:my_new_app/providers/chat_provider.dart' as chat_provider;

// A tela de UI, agora um StatelessWidget que consome o ChatProvider
class ChatScreen extends StatelessWidget {
  final Chat chatUser;
  const ChatScreen({super.key, required this.chatUser});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => chat_provider.ChatProvider(
        apiService: Provider.of<ApiService>(context, listen: false),
        otherUserId: chatUser.otherUser.id.toString(),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              CircleAvatar(
                backgroundImage: NetworkImage(chatUser.otherUser.urlFotoPerfil),
              ),
              const SizedBox(width: 10),
              Text(chatUser.otherUser.nome),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: Consumer<chat_provider.ChatProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoadingOldMessages &&
                      provider.messages.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (provider.messages.isEmpty) {
                    return const Center(
                      child: Text(
                        'Nenhuma mensagem encontrada. Comece a conversar!',
                      ),
                    );
                  }

                  return _buildMessageList(context, provider);
                },
              ),
            ),
            _buildInputArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageList(
    BuildContext context,
    chat_provider.ChatProvider provider,
  ) {
    return ListView.builder(
      reverse: true,
      controller: provider.scrollController,
      itemCount: provider.messages.length,
      itemBuilder: (context, index) {
        final message = provider.messages[index];
        final bool isMe = message.senderId == provider.currentUserId;

        return Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              // ✅ CORREÇÃO: Cor da bolha agora depende do remetente
              color: isMe ? AppColors.accent : Colors.grey[300],
              // ✅ CORREÇÃO: Bordas da bolha agora dependem do remetente
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: isMe
                    ? const Radius.circular(20)
                    : const Radius.circular(5),
                bottomRight: isMe
                    ? const Radius.circular(5)
                    : const Radius.circular(20),
              ),
            ),
            // Usa uma Column para lidar com a imagem e o texto.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Exibe a imagem se o URL existir.
                if (message.urlFotoPerfil != null &&
                    message.urlFotoPerfil!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      // Usa o operador '!' pois já verificamos que não é nulo.
                      child: Image.network(
                        message.urlFotoPerfil!,
                        width: 200,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Text('Falha ao carregar imagem.'),
                      ),
                    ),
                  ),
                // Exibe o texto se ele existir.
                if (message.text != null && message.text!.isNotEmpty)
                  Text(
                    // Usa o operador '!' pois já verificamos que não é nulo.
                    message.text!,
                    style: TextStyle(
                      color: isMe ? AppColors.onAccent : Colors.black,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInputArea() {
    return Consumer<chat_provider.ChatProvider>(
      builder: (context, provider, child) {
        switch (provider.chatConnectionState) {
          case chat_provider.ChatConnectionState.connecting:
            return const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(),
            );
          case chat_provider.ChatConnectionState.failed:
            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Erro de conexao. Verifique o servidor e tente novamente.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: () {
                        // Chamando o novo método público 'reconnect'
                        provider.reconnect();
                      },
                      child: const Text('Tentar Novamente'),
                    ),
                  ],
                ),
              ),
            );
          case chat_provider.ChatConnectionState.connected:
            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: provider.messageController,
                      decoration: InputDecoration(
                        hintText: 'Digite sua mensagem...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[200],
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                        ),
                      ),
                      onSubmitted: (_) {
                        if (provider.isMessageNotEmpty) {
                          provider.sendMessage();
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton(
                    onPressed: provider.isMessageNotEmpty
                        ? () {
                            print(
                              "pressionou o botão e tentou enviar mensagem",
                            );
                            provider.sendMessage();
                            print("pós provider.sendmessage()");
                          }
                        : null,
                    backgroundColor: AppColors.accent,
                    mini: true,
                    child: Icon(Icons.send, color: AppColors.onAccent),
                  ),
                ],
              ),
            );
          case chat_provider.ChatConnectionState.idle:
          default:
            return const SizedBox.shrink();
        }
      },
    );
  }
}
