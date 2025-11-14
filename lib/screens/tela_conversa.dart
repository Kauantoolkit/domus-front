import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/utils/app_colors.dart';
import 'package:my_new_app/models/chat.dart';
import 'package:my_new_app/models/message.dart';
import 'package:my_new_app/providers/chat_provider.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:my_new_app/screens/edit_contact_screen.dart';

class ChatScreen extends StatefulWidget {
  final Chat chatUser;
  const ChatScreen({super.key, required this.chatUser});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late ChatProvider _chatProvider;

  @override
  void initState() {
    super.initState();
    // 1. Cria a instância do ChatProvider UMA ÚNICA VEZ
    _chatProvider = ChatProvider(
      apiService: Provider.of<ApiService>(context, listen: false),
      otherUserId: widget.chatUser.otherUser.id.toString(),
    );

    // 2. 💡 CORREÇÃO: Inicia a lógica de chat/conexão imediatamente
    _chatProvider.initializeChat();
  }

  @override
  void dispose() {
    // Garante que o dispose do Provider seja chamado (e o STOMPClient desativado)
    _chatProvider.dispose();
    super.dispose();
  }

  void _showEmojiPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => EmojiPicker(
        onEmojiSelected: (category, emoji) {
          _chatProvider.messageController.text += emoji.emoji;
        },
        config: const Config(checkPlatformCompatibility: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Fornece a instância única e controlada do Provider
    return ChangeNotifierProvider<ChatProvider>.value(
      value: _chatProvider,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(80),
          child: Container(
            decoration: const BoxDecoration(color: AppColors.appBarBackground),
            child: SafeArea(
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios,
                      color: AppColors.inputLabel,
                      size: 18,
                    ),
                    onPressed: () => Navigator.pop(context, true),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              EditContactScreen(chatUser: widget.chatUser),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      radius: 14,
                      backgroundImage: NetworkImage(
                        widget.chatUser.otherUser.urlFotoPerfil,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(widget.chatUser.otherUser.nome),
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
                const SizedBox(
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
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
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
    return ListView.builder(
      reverse: true,
      controller: provider.scrollController,
      padding: const EdgeInsets.all(12),
      itemCount: provider.messages.length,
      itemBuilder: (context, index) {
        final message = provider.messages[index];
        final bool isMe = message.senderId == provider.currentUserId;

        return Row(
          mainAxisAlignment: isMe
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(right: 6.0),
                child: CircleAvatar(
                  radius: 14,
                  backgroundImage: NetworkImage(
                    widget.chatUser.otherUser.urlFotoPerfil,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.text ?? '',
                      style: const TextStyle(
                        color: AppColors.onBackground,
                        fontSize: 16,
                      ),
                    ),
                    if (isMe) _buildMessageStatus(message),
                  ],
                ),
              ),
            ),
          ],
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
        color = const Color.fromARGB(255, 165, 233, 167);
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
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            _getStatusText(status),
            style: TextStyle(fontSize: 10, color: color),
          ),
          const SizedBox(width: 4),
          Icon(icon, size: 12, color: color),
        ],
      ),
    );
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'sending':
        return 'Enviando...';
      case 'retrying':
        return 'Sincronizando...';
      case 'error':
        return 'Erro';
      case 'sent':
        return 'Enviada';
      default:
        return 'Enviada';
    }
  }

  String _getInputHintText(ChatConnectionState state) {
    switch (state) {
      case ChatConnectionState.connected:
      case ChatConnectionState.syncing:
        return 'Digite uma mensagem...';
      case ChatConnectionState.offline:
      case ChatConnectionState.failed:
        return 'Você está offline. As mensagens serão enviadas depois.';
      case ChatConnectionState.connecting:
        return 'Conectando ao servidor...';
      default:
        return 'Carregando...';
    }
  }

  Widget _buildInputArea() {
    return Consumer<ChatProvider>(
      builder: (context, provider, child) {
        final state = provider.chatConnectionState;
        const bool isEnabled = true;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
          child: Row(
            children: [
              IconButton(
                onPressed: () => _showEmojiPicker(context),
                icon: const Icon(
                  Icons.emoji_emotions,
                  color: AppColors.onBackground,
                  size: 24,
                ),
              ),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.inputFieldBackground,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: TextField(
                    controller: provider.messageController,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color.fromARGB(255, 27, 24, 24),
                    ),
                    enabled: isEnabled,
                    decoration: InputDecoration(
                      hintText: _getInputHintText(state),
                      hintStyle: const TextStyle(color: AppColors.inputLabel),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    onSubmitted: (_) {
                      if (provider.isMessageNotEmpty && isEnabled) {
                        provider.sendMessage();
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SendButton(
                enabled: provider.isMessageNotEmpty,
                onTap: provider.isMessageNotEmpty ? provider.sendMessage : null,
              ),
            ],
          ),
        );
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
              ? AppColors.icongrayy
              : AppColors.iconGray,
          radius: 24,
          child: const Icon(Icons.send, color: AppColors.onBackground),
        ),
      ),
    );
  }
}
