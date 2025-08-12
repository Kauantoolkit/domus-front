// Arquivo: lib/providers/chat_provider.dart

import 'package:flutter/material.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/models/message.dart';

enum ConnectionState { connecting, connected, failed, idle }

class ChatProvider with ChangeNotifier {
  final ApiService _apiService;
  final String _otherUserId;
  final String? _currentUserId;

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
    messageController.addListener(() {
      notifyListeners();
    });
  }

  ConnectionState get connectionState => _connectionState;
  bool get isLoadingOldMessages => _isLoadingOldMessages;
  List<Message> get messages => _messages;
  String? get currentUserId => _currentUserId;
  bool get isMessageNotEmpty => messageController.text.trim().isNotEmpty;

  void reconnect() {
    _initChat();
  }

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

  void _onConnect(StompFrame frame) {
    _connectionState = ConnectionState.connected;
    notifyListeners();
    print("Conectado com sucesso");

    _stompClient?.subscribe(
      destination: '/topic/chat/$_chatId',
      callback: (StompFrame frame) {
        if (frame.body != null) {
          try {
            print('DEBUG (RECEBIDO): Corpo da mensagem: ${frame.body}');
            final Map<String, dynamic> json = jsonDecode(frame.body!);

            // ✅ CORREÇÃO: Passando o campo 'remetenteNome' do JSON para o modelo.
            // Isso evita a falha 'Null' is not a subtype of 'String'.
            final message = Message.fromJson({
              'senderId': json['remetenteId'].toString(),
              'receiverId': _currentUserId,
              'text': json['conteudo'],
              'timestamp': DateTime.parse(
                json['dataEnvio'],
              ).millisecondsSinceEpoch,
              // Adicione esta linha se seu modelo Message espera um nome do remetente
              // e a chave no seu modelo se chama 'senderName'
              // 'senderName': json['remetenteNome'],
            });

            _messages.insert(0, message);
            notifyListeners();
            _scrollToBottom();
          } catch (e) {
            print('Erro ao decodificar a mensagem JSON: $e');
          }
        }
      },
    );
  }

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

  void sendMessage() {
    if (_connectionState != ConnectionState.connected ||
        _stompClient == null ||
        _chatId == null ||
        _currentUserId == null ||
        !isMessageNotEmpty) {
      return;
    }

    final String messageText = messageController.text;
    messageController.clear();

    final messagePayload = {
      'remetenteId': _currentUserId,
      'conteudo': messageText.trim(),
      'dataEnvio': DateTime.now().toIso8601String(),
    };

    _stompClient?.send(
      destination: '/app/chat/$_chatId',
      body: json.encode(messagePayload),
    );
  }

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
