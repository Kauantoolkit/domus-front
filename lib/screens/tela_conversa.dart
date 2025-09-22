import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/utils/app_colors.dart';
import 'package:my_new_app/models/chat.dart';
import 'package:my_new_app/providers/chat_provider.dart' as chat_provider;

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
        backgroundColor: AppColors.background,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.appBarBackground,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
            ),
            child: SafeArea(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        size: 32,
                        color: AppColors.iconGray,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Image.asset(
                    'assets/images/logo.png',
                    height: 36,
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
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

  Widget _buildMessageList(
      BuildContext context, chat_provider.ChatProvider provider) {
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
                  backgroundImage: (chatUser.otherUser.urlFotoPerfil != null &&
                          chatUser.otherUser.urlFotoPerfil!.isNotEmpty)
                      ? NetworkImage(chatUser.otherUser.urlFotoPerfil!)
                      : null,
                  child: (chatUser.otherUser.urlFotoPerfil == null ||
                          chatUser.otherUser.urlFotoPerfil!.isEmpty)
                      ? const Icon(Icons.person, size: 28)
                      : null,
                ),
              ),
            Flexible(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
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
                    onTap:
                        provider.isMessageNotEmpty ? provider.sendMessage : null,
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
          backgroundColor: widget.enabled
              ? AppColors.iconGray
              : AppColors.iconGray.withOpacity(0.5),
          radius: 24,
          child: const Icon(Icons.send, color: AppColors.onBackground),
        ),
      ),
    );
  }
}
