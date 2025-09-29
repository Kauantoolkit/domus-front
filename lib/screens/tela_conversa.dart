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
        backgroundColor: AppColors.background,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.appBarBackground,
            ),
            child: SafeArea(
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios,
                      color: AppColors.inputLabel,
                      size: 18,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  CircleAvatar(
                    radius: 14,
                    backgroundImage: NetworkImage(
                      chatUser.otherUser.urlFotoPerfil,
                    ),
                  ),
                  const Spacer(),
                  Image.asset('assets/images/logo.png', height: 36),
                  const Spacer(flex: 2), 
                ],
              ),
            ),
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
                  if (provider.messages.isEmpty) {
                    return const Center(
                      child: Text(
                        'Nenhuma mensagem. Comece a conversar!',
                        style: TextStyle(color: AppColors.onBackground),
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
      padding: const EdgeInsets.all(12),
      itemCount: provider.messages.length,
      itemBuilder: (context, index) {
        final message = provider.messages[index];
        final bool isMe = message.senderId == provider.currentUserId;

        return Row(
          mainAxisAlignment:
              isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(right: 6.0),
                child: CircleAvatar(
                  radius: 14,
                  backgroundImage: NetworkImage(
                    chatUser.otherUser.urlFotoPerfil,
                  ),
                ),
              ),
            Flexible(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isMe
                      ? AppColors.secondaryMessage
                      : AppColors.primaryMessage,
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
                child: Text(
                  message.text ?? '',
                  style: const TextStyle(
                    color: AppColors.onBackground,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInputArea() {
    return Consumer<chat_provider.ChatProvider>(
      builder: (context, provider, child) {
        switch (provider.chatConnectionState) {
          case chat_provider.ChatConnectionState.connecting:
            return const LinearProgressIndicator();
          case chat_provider.ChatConnectionState.failed:
            return Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Erro de conexão. Tente novamente.',
                    style: TextStyle(color: Colors.red),
                  ),
                  ElevatedButton(
                    onPressed: provider.reconnect,
                    child: const Text('Recarregar'),
                  ),
                ],
              ),
            );
          case chat_provider.ChatConnectionState.connected:
            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.inputFieldBackground,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: TextField(
                        controller: provider.messageController,
                        style: const TextStyle(fontSize: 16),
                        decoration: const InputDecoration(
                          hintText: 'Digite uma mensagem...',
                          hintStyle: TextStyle(color: AppColors.inputLabel),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                        ),
                        onSubmitted: (_) {
                          if (provider.isMessageNotEmpty) {
                            provider.sendMessage();
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SendButton(
                    enabled: provider.isMessageNotEmpty,
                    onTap: provider.isMessageNotEmpty
                        ? provider.sendMessage
                        : null,
                  ),
                ],
              ),
            );
          case chat_provider.ChatConnectionState.idle:
            return const SizedBox.shrink();
        }
      },
    );
  }
}

class SendButton extends StatefulWidget {
  final bool enabled;
  final VoidCallback? onTap;

  const SendButton({super.key, required this.enabled, this.onTap});

  @override
  State<SendButton> createState() => _SendButtonState();
}

class _SendButtonState extends State<SendButton> {
  double _scale = 1.0;

  void _onTapDown(TapDownDetails details) {
    if (widget.enabled) setState(() => _scale = 0.85);
  }

  void _onTapUp(TapUpDetails details) {
    if (widget.enabled) {
      setState(() => _scale = 1.0);
      widget.onTap?.call();
    }
  }

  void _onTapCancel() {
    if (widget.enabled) setState(() => _scale = 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
        child: CircleAvatar(
          backgroundColor:
              widget.enabled ? AppColors.icongrayy : AppColors.iconGray,
          radius: 24,
          child: const Icon(Icons.send, color: AppColors.onBackground),
        ),
      ),
    );
  }
}
