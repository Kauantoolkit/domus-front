import 'package:flutter/material.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart';

import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/models/message.dart';

// ✅ Enum para gerenciar o estado da conexão
enum ChatConnectionState { connecting, connected, failed, idle }

class ChatProvider with ChangeNotifier {
  final ApiService _apiService;
  final String _otherUserId;
  final String? _currentUserId;
  final String? _currentUserName;

  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  StompClient? _stompClient;
  int? _chatId;

  ChatConnectionState _chatConnectionState = ChatConnectionState.idle;
  bool _isLoadingOldMessages = false;
  final List<Message> _messages = [];

  ChatProvider({required ApiService apiService, required String otherUserId})
    : _apiService = apiService,
      _otherUserId = otherUserId,
      _currentUserId = apiService.getUserId(),
      _currentUserName = apiService.getUserName() {
    print(
      "debugando... userId: ${_currentUserId ?? 'null'}, userName: ${_currentUserName ?? 'null'}, otherUserId: ${_otherUserId ?? 'null'}",
    );
    _initChat();
    messageController.addListener(() {
      notifyListeners();
    });
  }

  ChatConnectionState get chatConnectionState => _chatConnectionState;
  bool get isLoadingOldMessages => _isLoadingOldMessages;
  List<Message> get messages => _messages;
  String? get currentUserId => _currentUserId;
  bool get isMessageNotEmpty => messageController.text.trim().isNotEmpty;

  void reconnect() {
    _initChat();
  }

  void _initChat() async {
    if (_currentUserId == null) {
      _chatConnectionState = ChatConnectionState.failed;
      notifyListeners();
      return;
    }

    _chatConnectionState = ChatConnectionState.connecting;
    notifyListeners();

    try {
      _chatId = await _apiService.getOrCreateChatWithUser(
        otherUserId: _otherUserId,
      );

      if (_chatId != null) {
        _connectToWebSocket();
        _fetchOldMessages();
      } else {
        _chatConnectionState = ChatConnectionState.failed;
        notifyListeners();
      }
    } catch (e) {
      print('Erro ao buscar/criar o chat: $e');
      _chatConnectionState = ChatConnectionState.failed;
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
        url: _apiService.getWebSocketUrl(),
        onConnect: (frame) => _onConnect(frame),
        onWebSocketError: (error) {
          print('Erro no WebSocket: $error');
          _chatConnectionState = ChatConnectionState.failed;
          notifyListeners();
        },
        onWebSocketDone: () {
          _chatConnectionState = ChatConnectionState.failed;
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
    _chatConnectionState = ChatConnectionState.connected;
    notifyListeners();
    print("Conectado com sucesso");

    _stompClient?.subscribe(
      destination: '/topic/chat/$_chatId',
      callback: (StompFrame frame) {
        if (frame.body != null) {
          try {
            print('DEBUG (RECEBIDO): Corpo da mensagem: ${frame.body}');
            final Map<String?, dynamic> json = jsonDecode(frame.body!);

            final receivedMessage = Message(
              id: json['id'] as int?,
              senderId: json['remetenteId'].toString(),
              text: json['conteudo'] as String?,
              urlFotoPerfil: json['urlFotoPerfil'] as String?,
              senderName: json['remetenteNome'] as String? ?? 'Desconhecido',
              receiverId: _otherUserId,
              timestamp: DateTime.parse(json['dataEnvio']),
              localId: json['localId'] as String?,
              status: 'sent',
            );

            final localIndex = _messages.indexWhere(
              (msg) =>
                  msg.localId != null && msg.localId == receivedMessage.localId,
            );

            if (localIndex != -1) {
              _messages[localIndex] = receivedMessage;
            } else {
              _messages.insert(0, receivedMessage);
            }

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

  void sendMessage() async {
    if (!isMessageNotEmpty || _chatId == null) {
      print("❌ FALHOU: Mensagem está vazia ou chatId é nulo.");
      return;
    }

    final String messageText = messageController.text.trim();
    final localId = const Uuid().v4();

    final temporaryMessage = Message(
      id: -1,
      senderId: _currentUserId!,
      text: messageText,
      senderName: _currentUserName ?? 'Eu',
      receiverId: _otherUserId,
      timestamp: DateTime.now(),
      localId: localId,
      status: 'sending',
    );
    _messages.insert(0, temporaryMessage);
    messageController.clear();
    notifyListeners();
    _scrollToBottom();

    try {
      // Primeiro, tenta enviar via STOMP (recomendado: servidor com @MessageMapping)
      if (_stompClient?.isActive == true) {
        final payload = jsonEncode({
          'conteudo': messageText,
          'localId': localId,
        });

        try {
          _stompClient?.send(
            destination: '/app/chat/$_chatId', // confirme com seu servidor
            body: payload,
          );
          print('DEBUG: mensagem enviada via STOMP (localId=$localId)');
          // Ao enviar por STOMP, o servidor deve persistir e fazer convertAndSend
          // para /topic/chat/{chatId} — quando isso ocorrer, o subscribe receberá
          // o DTO com o mesmo localId e a mensagem temporária será substituída.
          return;
        } catch (e) {
          print('DEBUG: falha ao enviar via STOMP: $e — farei fallback HTTP');
          // prossegue para fallback HTTP
        }
      }

      // Fallback: enviar via HTTP. Se o backend também publicar via STOMP,
      // a subscription receberá o broadcast.
      final Message? resp = await _apiService.sendMessage(
        chatId: _chatId!,
        messageContent: messageText,
        localId: localId,
      );

      print('DEBUG sendMessage: HTTP response (Message?): $resp');

      // Atualiza temporário com status 'sent' usando o Message retornado pelo ApiService
      final index = _messages.indexWhere((m) => m.localId == localId);
      if (index != -1) {
        if (resp != null && resp.id != null) {
          _messages[index] = _messages[index].copyWith(
            id: resp.id,
            status: 'sent',
          );
        } else {
          _messages[index] = _messages[index].copyWith(status: 'sent');
        }
        notifyListeners();
      }

      print("✅ Requisição HTTP POST para enviar mensagem enviada com sucesso.");
    } catch (e) {
      print("❌ Erro ao enviar a mensagem via HTTP POST: $e");

      final index = _messages.indexWhere((msg) => msg.localId == localId);
      if (index != -1) {
        _messages[index] = _messages[index].copyWith(status: 'error');
        notifyListeners();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.jumpTo(scrollController.position.minScrollExtent);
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
