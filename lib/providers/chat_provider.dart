import 'package:flutter/material.dart';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';
import 'dart:async';
import 'dart:convert';
import 'package:uuid/uuid.dart';

import 'package:my_new_app/services/api_service.dart';
import 'package:my_new_app/services/chat_storage_service.dart';
import 'package:my_new_app/models/message.dart';

enum ChatConnectionState {
  connecting,
  connected,
  failed,
  idle,
  offline,
  syncing,
}

class ChatProvider with ChangeNotifier {
  final ApiService _apiService;
  final ChatStorageService _storageService = ChatStorageService();
  final String _otherUserId;
  final String? _currentUserId;
  final String? _currentUserName;

  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  StompClient? _stompClient;
  int? _chatId;

  ChatConnectionState _chatConnectionState = ChatConnectionState.idle;
  bool _isLoadingOldMessages = false;
  bool _isSyncing = false;
  final List<Message> _messages = [];

  Timer? _reconnectTimer;
  Timer? _syncTimer;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 10;

  ChatProvider({required ApiService apiService, required String otherUserId})
    : _apiService = apiService,
      _otherUserId = otherUserId,
      _currentUserId = apiService.getUserId(),
      _currentUserName = apiService.getUserName() {
    _initChat();
    messageController.addListener(() {
      notifyListeners();
    });
    _startSyncTimer();
  }

  ChatConnectionState get chatConnectionState => _chatConnectionState;
  bool get isLoadingOldMessages => _isLoadingOldMessages;
  bool get isSyncing => _isSyncing;
  List<Message> get messages => _messages;
  String? get currentUserId => _currentUserId;
  bool get isMessageNotEmpty => messageController.text.trim().isNotEmpty;

  Future<void> _initChat() async {
    if (_currentUserId == null) {
      _updateConnectionState(ChatConnectionState.failed);
      return;
    }

    _updateConnectionState(ChatConnectionState.connecting);

    try {
      _chatId = await _apiService.getOrCreateChatWithUser(
        otherUserId: _otherUserId,
      );

      if (_chatId != null) {
        await _loadCachedMessages();
        _connectToWebSocket();
        _fetchServerMessages();
      } else {
        _chatId = -1;
        await _loadCachedMessages();
        _updateConnectionState(ChatConnectionState.offline);
      }
    } catch (e) {
      _chatId = -1;
      await _loadCachedMessages();
      _updateConnectionState(ChatConnectionState.offline);
      throw Exception('Erro ao inicializar chat: $e');
    }
  }

  Future<void> _loadCachedMessages() async {
    try {
      List<Message> cachedMessages;
      
      if (_chatId != null && _chatId! > 0) {
        print('🟢 CACHE: Carregando mensagens por chatId: $_chatId');
        cachedMessages = await _storageService.getChatMessages(_chatId!);
      } else {
        print('🟡 CACHE: Carregando mensagens por userId: $_otherUserId (OFFLINE)');
        cachedMessages = await _storageService.getChatMessagesByUserId(_otherUserId);
      }
      
      print('📱 CACHE: ${cachedMessages.length} mensagens carregadas do cache');
      _messages.clear();
      _messages.addAll(cachedMessages);
      _sortMessages();
      notifyListeners();
    } catch (e) {
      throw Exception('Erro ao carregar mensagens do cache: $e');
    }
  }

  void _connectToWebSocket() {
    if (_stompClient?.isActive == true || _chatId == null || _chatId! <= 0) {
      return;
    }

    if (_reconnectAttempts >= _maxReconnectAttempts) {
      _updateConnectionState(ChatConnectionState.offline);
      return;
    }

    final authToken = _apiService.getAuthToken();

    try {
      _stompClient = StompClient(
        config: StompConfig(
          url: _apiService.getWebSocketUrl(),
          onConnect: (frame) => _onConnect(frame),
          onWebSocketError: (error) {
            _handleConnectionError();
            throw Exception('Erro no WebSocket: $error');
          },
          onWebSocketDone: () {
            _handleConnectionError();
          },
          webSocketConnectHeaders: {'Authorization': 'Bearer $authToken'},
          onStompError: (frame) => throw Exception('Erro STOMP: ${frame.body}'),
          reconnectDelay: const Duration(seconds: 3),
        ),
      );

      _stompClient?.activate();
      _reconnectAttempts++;
    } catch (e) {
      _handleConnectionError();
      throw Exception('Erro ao conectar WebSocket: $e');
    }
  }

  void _onConnect(StompFrame frame) {
    _reconnectAttempts = 0;
    _updateConnectionState(ChatConnectionState.connected);
    _cancelReconnectTimer();

    _stompClient?.subscribe(
      destination: '/topic/chat/$_chatId',
      callback: (StompFrame frame) {
        if (frame.body != null) {
          _handleIncomingMessage(frame.body!);
        }
      },
    );

    _syncPendingMessages();
  }

  Future<void> sendMessage() async {
    if (!isMessageNotEmpty) return;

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

    _addMessageToUI(temporaryMessage);
    messageController.clear();

    await _saveMessageToCache(temporaryMessage);

    if (_chatConnectionState == ChatConnectionState.connected) {
      await _sendMessageToServer(temporaryMessage);
    } else {
      await _saveAsPendingMessage(temporaryMessage);
      _updateConnectionState(ChatConnectionState.offline);
    }
  }

  void _addMessageToUI(Message message) {
    _messages.insert(0, message);
    _sortMessages();
    notifyListeners();
    _scrollToBottom();
  }

  Future<void> _saveMessageToCache(Message message) async {
    if (_chatId == null) return;

    try {
      await _storageService.saveMessage(message, _chatId!);
    } catch (e) {
      throw Exception('Erro ao salvar mensagem no cache: $e');
    }
  }

  Future<void> _sendMessageToServer(Message message) async {
    try {
      _updateMessageStatus(message.localId!, 'sending');

      if (_stompClient?.isActive == true) {
        final payload = jsonEncode({
          'conteudo': message.text,
          'localId': message.localId,
        });

        _stompClient?.send(destination: '/app/chat/$_chatId', body: payload);
        return;
      }

      final Message? response = await _apiService.sendMessage(
        chatId: _chatId!,
        messageContent: message.text!,
        localId: message.localId!,
      );

      if (response != null && response.id != null) {
        final updatedMessage = message.copyWith(
          id: response.id,
          status: 'sent',
        );

        _updateMessageInUI(updatedMessage);
        await _saveMessageToCache(updatedMessage);

        await _storageService.removePendingMessage(message.localId!);
      }
    } catch (e) {
      await _saveAsPendingMessage(message);
      _updateMessageStatus(message.localId!, 'error');
    }
  }

  Future<void> _saveAsPendingMessage(Message message) async {
    if (_chatId == null) return;

    try {
      await _storageService.savePendingMessage(
        localId: message.localId!,
        chatId: _chatId!,
        content: message.text!,
        timestamp: message.timestamp,
      );
      _updateMessageStatus(message.localId!, 'pending');
    } catch (e) {
      throw Exception('Erro ao salvar mensagem pendente: $e');
    }
  }

  void _startSyncTimer() {
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_chatConnectionState == ChatConnectionState.connected) {
        _syncPendingMessages();
      }
    });
  }

  Future<void> _syncPendingMessages() async {
    if (_isSyncing || _chatId == null || _chatId! <= 0) return;

    _isSyncing = true;
    _updateConnectionState(ChatConnectionState.syncing);

    try {
      final pendingMessages = await _storageService.getPendingMessages(
        _chatId!,
      );
      if (pendingMessages.isEmpty) {
        if (_stompClient?.isActive == true) {
          _updateConnectionState(ChatConnectionState.connected);
        }
        _isSyncing = false;
        return;
      }

      for (final pending in pendingMessages) {
        final localId = pending['local_id'] as String;
        _updateMessageStatus(
          localId,
          'retrying',
        );
      }

      for (final pending in pendingMessages) {
        final message = Message(
          id: -1,
          senderId: _currentUserId!,
          text: pending['content'] as String,
          senderName: _currentUserName ?? 'Eu',
          receiverId: _otherUserId,
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            pending['timestamp'] as int,
          ),
          localId: pending['local_id'] as String,
          status: 'retrying',
        );

        await _sendMessageToServer(message);
        await Future.delayed(const Duration(milliseconds: 200));
      }
    } catch (e) {
      throw Exception('Erro na sincronização: $e');
    } finally {
      _isSyncing = false;
      if (_chatConnectionState == ChatConnectionState.syncing) {
        _updateConnectionState(ChatConnectionState.connected);
      }
    }
  }

  void _handleIncomingMessage(String body) {
    try {
      final Map<String, dynamic> json = jsonDecode(body);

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

      _addOrUpdateMessage(receivedMessage);

      _saveMessageToCache(receivedMessage);
      if (receivedMessage.localId != null) {
        _storageService.removePendingMessage(receivedMessage.localId!);
      }
    } catch (e) {
      throw Exception('Erro ao processar mensagem recebida: $e');
    }
  }

  void _addOrUpdateMessage(Message newMessage) {
    final existingIndex = _messages.indexWhere((msg) {
      if (newMessage.localId != null && msg.localId == newMessage.localId) {
        return true;
      }
      if (newMessage.id != null &&
          msg.id != null &&
          msg.id != -1 &&
          msg.id == newMessage.id) {
        return true;
      }
      return false;
    });

    if (existingIndex != -1) {
      _messages[existingIndex] = newMessage;
    } else {
      _messages.insert(0, newMessage);
      _sortMessages();
    }
    notifyListeners();
    _scrollToBottom();
  }

  void _updateConnectionState(ChatConnectionState newState) {
    if (_chatConnectionState != newState) {
      _chatConnectionState = newState;
      notifyListeners();
    }
  }

  void _updateMessageStatus(String localId, String status) {
    final index = _messages.indexWhere((msg) => msg.localId == localId);
    if (index != -1) {
      _messages[index] = _messages[index].copyWith(status: status);
      notifyListeners();

      if (_chatId != null) {
        _storageService.updateMessageStatus(localId, status).catchError((e) {
          throw Exception('Erro ao atualizar status no cache: $e');
        });
      }
    }
  }

  void _updateMessageInUI(Message message) {
    final index = _messages.indexWhere((msg) => msg.localId == message.localId);
    if (index != -1) {
      _messages[index] = message;
      notifyListeners();
    }
  }

  void _handleConnectionError() {
    _updateConnectionState(ChatConnectionState.failed);
    _scheduleReconnection();
  }

  void _scheduleReconnection() {
    _cancelReconnectTimer();

    if (_reconnectAttempts < _maxReconnectAttempts) {
      _reconnectTimer = Timer(const Duration(seconds: 5), () {
        if (_chatConnectionState != ChatConnectionState.connected) {
          _connectToWebSocket();
        }
      });
    } else {
      _updateConnectionState(ChatConnectionState.offline);
    }
  }

  void _cancelReconnectTimer() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
  }

  Future<void> _fetchServerMessages() async {
    if (_chatId == null || _chatId! <= 0 || _isLoadingOldMessages) return;

    _isLoadingOldMessages = true;
    notifyListeners();

    try {
      final serverMessages = await _apiService.fetchChatMessages(_chatId!);

      for (final serverMessage in serverMessages) {
        if (!_messages.any((msg) => msg.id == serverMessage.id)) {
          _messages.add(serverMessage);
          await _saveMessageToCache(serverMessage);
        }
      }

      _sortMessages();
      notifyListeners();
    } catch (e) {
      throw Exception('Erro ao carregar mensagens do servidor: $e');
    } finally {
      _isLoadingOldMessages = false;
      notifyListeners();
    }
  }

  void _sortMessages() {
    _messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.minScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void reconnect() {
    _reconnectAttempts = 0;
    _cancelReconnectTimer();
    _initChat();
  }

  @override
  void dispose() {
    _cancelReconnectTimer();
    _syncTimer?.cancel();
    _stompClient?.deactivate();
    _storageService.close();
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }
}
