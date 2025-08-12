import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/utils/app_colors.dart';
import 'package:my_new_app/models/chat.dart';
import 'package:my_new_app/models/message.dart';

// Enum para representar o estado da conexao do WebSocket
enum ConnectionState { connecting, connected, failed, idle }

// Classe de estado (Provider) para gerenciar a logica do chat
class ChatProvider with ChangeNotifier {
  final ApiService _apiService;
  final String _otherUserId;
  final String? _currentUserId;

  // Controlador de texto agora e gerenciado pelo provider
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  StompClient? _stompClient;
  int? _chatId;

  ConnectionState _connectionState = ConnectionState.idle;
  bool _isLoadingOldMessages = false;
  final List<Message> _messages = [];

  ChatProvider({required ApiService apiService, required String otherUserId})
    : _apiService = apiService,
      _otherUserId = otherUserId,
      _currentUserId = apiService.getUserId() {
    _initChat();
    // Adiciona listener para notificar quando o texto muda
    messageController.addListener(() {
      notifyListeners();
    });
  }

  // Getters para expor o estado
  ConnectionState get connectionState => _connectionState;
  bool get isLoadingOldMessages => _isLoadingOldMessages;
  List<Message> get messages => _messages;
  String? get currentUserId => _currentUserId;
  bool get isMessageNotEmpty => messageController.text.isNotEmpty;

  // Inicializa o chat buscando ou criando e depois conectando
  void _initChat() async {
    if (_currentUserId == null) {
      _connectionState = ConnectionState.failed;
      notifyListeners();
      return;
    }

    _connectionState = ConnectionState.connecting;
    notifyListeners();

    try {
      _chatId = await _apiService.getOrCreateChatWithUser(
        otherUserId: _otherUserId,
      );

      if (_chatId != null) {
        _connectToWebSocket();
        _fetchOldMessages();
      } else {
        _connectionState = ConnectionState.failed;
        notifyListeners();
      }
    } catch (e) {
      print('Erro ao buscar/criar o chat: $e');
      _connectionState = ConnectionState.failed;
      notifyListeners();
    }
  }

  // Conecta ao WebSocket
  void _connectToWebSocket() {
    if (_stompClient?.isActive == true || _chatId == null) {
      return;
    }

    final authToken = _apiService.getAuthToken();
    _stompClient = StompClient(
      config: StompConfig(
        url: 'ws://localhost:8080/ws',
        onConnect: (frame) => _onConnect(frame),
        onWebSocketError: (error) {
          print('Erro no WebSocket: $error');
          _connectionState = ConnectionState.failed;
          notifyListeners();
        },
        onWebSocketDone: () {
          _connectionState = ConnectionState.failed;
          notifyListeners();
          print('WebSocket desconectado.');
        },
        webSocketConnectHeaders: {'Authorization': 'Bearer $authToken'},
        onStompError: (frame) => print('Erro STOMP: ${frame.body}'),
      ),
    );
    _stompClient?.activate();
  }

  // Logica de conexao bem-sucedida
  void _onConnect(StompFrame frame) {
    _connectionState = ConnectionState.connected;
    notifyListeners();
    print("Conectado com sucesso");

    _stompClient?.subscribe(
      destination: '/topic/chat/$_chatId',
      callback: (StompFrame frame) {
        if (frame.body != null) {
          final Map<String, dynamic> json = jsonDecode(frame.body!);
          final Message message = Message.fromJson(json);
          _messages.add(message);
          notifyListeners();
          _scrollToBottom();
        }
      },
    );
  }

  // Carrega mensagens antigas da API REST
  void _fetchOldMessages() async {
    if (_chatId == null || _isLoadingOldMessages) {
      return;
    }

    _isLoadingOldMessages = true;
    notifyListeners();

    try {
      final List<Message> oldMessages = await _apiService.fetchChatMessages(
        _chatId!,
      );
      _messages.insertAll(0, oldMessages);
    } catch (e) {
      print('Erro ao carregar mensagens antigas: $e');
    } finally {
      _isLoadingOldMessages = false;
      notifyListeners();
      _scrollToBottom();
    }
  }

  // Envia uma nova mensagem
  void sendMessage() {
    if (_connectionState == ConnectionState.connected &&
        _stompClient != null &&
        _chatId != null &&
        _currentUserId != null &&
        isMessageNotEmpty) {
      // CORREÇÃO: As chaves do payload agora correspondem aos campos esperados pelo DTO no backend.
      final messagePayload = {
        'remetenteId': _currentUserId,
        'conteudo': messageController.text,
        'dataEnvio': DateTime.now()
            .toIso8601String(), // Formato ISO para garantir a compatibilidade
      };
      _stompClient?.send(
        destination: '/app/chat/$_chatId',
        body: json.encode(messagePayload),
      );
      messageController.clear();
    }
  }

  // Rola a lista de mensagens para o final
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _stompClient?.deactivate();
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }
}

// A tela de UI, agora um StatelessWidget que consome o ChatProvider
class ChatScreen extends StatelessWidget {
  final Chat chatUser;
  const ChatScreen({super.key, required this.chatUser});

  @override
  Widget build(BuildContext context) {
    // Envolve a tela com o ChangeNotifierProvider para gerenciar o estado
    return ChangeNotifierProvider(
      create: (_) => ChatProvider(
        apiService: Provider.of<ApiService>(context, listen: false),
        // CORRECAO: Usando o ID do outro usuario do chat
        otherUserId: chatUser.otherUser.id.toString(),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              // Acessando a URL da imagem a partir do 'otherUser'
              CircleAvatar(
                backgroundImage: NetworkImage(chatUser.otherUser.imageUrl),
              ),
              const SizedBox(width: 10),
              // Acessando o nome a partir do 'otherUser'
              Text(chatUser.otherUser.nome),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: Consumer<ChatProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoadingOldMessages &&
                      provider.messages.isEmpty) {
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

  Widget _buildMessageList(BuildContext context, ChatProvider provider) {
    return ListView.builder(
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
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              message.text,
              style: TextStyle(color: isMe ? AppColors.onAccent : Colors.black),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInputArea() {
    return Consumer<ChatProvider>(
      builder: (context, provider, child) {
        switch (provider.connectionState) {
          case ConnectionState.connecting:
            return const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(),
            );
          case ConnectionState.failed:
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
                        provider.dispose();
                        provider._initChat();
                      },
                      child: const Text('Tentar Novamente'),
                    ),
                  ],
                ),
              ),
            );
          case ConnectionState.connected:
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
                            provider.sendMessage();
                          }
                        : null,
                    backgroundColor: AppColors.accent,
                    mini: true,
                    child: Icon(Icons.send, color: AppColors.onAccent),
                  ),
                ],
              ),
            );
          case ConnectionState.idle:
          default:
            return const SizedBox.shrink();
        }
      },
    );
  }
}
