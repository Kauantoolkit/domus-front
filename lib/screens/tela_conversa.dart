import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/utils/app_colors.dart';
import 'package:my_new_app/models/chat.dart';
import 'package:my_new_app/models/message.dart';
import 'package:my_new_app/providers/chat_provider.dart';


class ChatScreen extends StatelessWidget {
  final Chat chatUser;
  const ChatScreen({super.key, required this.chatUser});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ChatProvider(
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
            _buildConnectionStatus(),
            Expanded(
              child: Consumer<ChatProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoadingOldMessages && provider.messages.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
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

  Widget _buildConnectionStatus() {
    return Consumer<ChatProvider>(
      builder: (context, provider, child) {
        final state = provider.chatConnectionState;
        
        if (state == ChatConnectionState.syncing) {
          return Container(
            color: Colors.blue[50],
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(
                  'Sincronizando mensagens...',
                  style: TextStyle(color: Colors.blue[700], fontSize: 12),
                ),
              ],
            ),
          );
        }
        
        if (state == ChatConnectionState.connecting) {
          return LinearProgressIndicator(
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
          );
        }
        
        if (state == ChatConnectionState.failed) {
          return Container(
            color: Colors.red[50],
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.wifi_off, size: 16, color: Colors.red[700]),
                const SizedBox(width: 8),
                Text(
                  'Erro de conexão',
                  style: TextStyle(color: Colors.red[700], fontSize: 12),
                ),
              ],
            ),
          );
        }
        
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildMessageList(BuildContext context, ChatProvider provider) {
    if (provider.messages.isEmpty) {
      return const Center(
        child: Text('Nenhuma mensagem encontrada. Comece a conversar!'),
      );
    }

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
              color: isMe ? AppColors.accent : Colors.grey[300],
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(5),
                bottomRight: isMe ? const Radius.circular(5) : const Radius.circular(20),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.text != null && message.text!.isNotEmpty)
                  Text(
                    message.text!,
                    style: TextStyle(
                      color: isMe ? AppColors.onAccent : Colors.black,
                    ),
                  ),
                if (isMe) _buildMessageStatus(message),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageStatus(Message message) {
    final status = message.status ?? 'sent';
    
    IconData icon;
    Color color;
    
    switch (status) {
      case 'sending':
        icon = Icons.access_time;
        color = Colors.orange;
        break;
      case 'error':
        icon = Icons.error_outline;
        color = Colors.red;
        break;
      case 'sent':
        icon = Icons.check;
        color = Colors.green;
        break;
      case 'retrying':
        icon = Icons.sync;
        color = Colors.blue;
        break;
      default:
        icon = Icons.check;
        color = Colors.grey;
    }
    
    return Padding(
      padding: const EdgeInsets.only(top: 4.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            _getStatusText(status),
            style: TextStyle(fontSize: 10, color: color),
          ),
        ],
      ),
    );
  }

  String _getStatusText(String status) {
  switch (status) {
    case 'sending': return 'Enviando...';
    case 'retrying': return 'Sincronizando...';
    case 'error': return 'Erro';
    case 'sent': return 'Enviada';
    default: return 'Enviada';
  }
}

  Widget _buildInputArea() {
    return Consumer<ChatProvider>(
      builder: (context, provider, child) {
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
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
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
                onPressed: provider.isMessageNotEmpty ? provider.sendMessage : null,
                backgroundColor: AppColors.accent,
                mini: true,
                child: Icon(Icons.send, color: AppColors.onAccent),
              ),
            ],
          ),
        );
      },
    );
  }
}