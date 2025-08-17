// lib/chat_service.dart

import 'dart:async';
import 'dart:convert';
import 'package:stomp_dart_client/stomp.dart';
import 'package:stomp_dart_client/stomp_config.dart';
import 'package:stomp_dart_client/stomp_frame.dart';

import 'package:my_new_app/models/message.dart';

class ChatService {
  final String _baseUrl = 'http://localhost:8080/ws';     //websocket adress
  StompClient? _stompClient;
  final StreamController<Message> _messageController =
      StreamController.broadcast();
  final String _authToken;

  // Construtor que recebe o token de autenticação
  ChatService(this._authToken);

  // Stream para ouvir novas mensagens
  Stream<Message> get messages => _messageController.stream;

  // Conecta ao servidor WebSocket
  void connect() {
    _stompClient = StompClient(
      config: StompConfig(
        url: _baseUrl,
        onConnect: _onConnect,
        onWebSocketError: (dynamic error) => print('Erro no WebSocket: $error'),
        beforeConnect: () async {
          print('Conectando ao WebSocket...');
        },
        // Adiciona o token de autenticação nos cabeçalhos
        stompConnectHeaders: {'Authorization': 'Bearer $_authToken'},
      ),
    );
    _stompClient!.activate();
  }

  // Lógica executada após a conexão bem-sucedida
  void _onConnect(StompFrame frame) {
    print('Conectado ao servidor STOMP');
    // TODO: Assinar o tópico de chat do usuário logado
    // Por exemplo: _stompClient!.subscribe(
    //     destination: '/user/topic/messages',
    //     callback: (frame) {
    //       final message = Message.fromJson(json.decode(frame.body!));
    //       _messageController.add(message);
    //     }
    // );
  }

  // Envia uma mensagem para o servidor
  void sendMessage(int recipientId, String content) {
    if (_stompClient != null && _stompClient!.connected) {
      final message = {'recipientId': recipientId, 'content': content};
      // TODO: Ajuste o destino para o endpoint de envio de mensagens do seu backend
      _stompClient!.send(destination: '/api/v1/chats/{chatId}/mensagens', body: json.encode(message));
    }
  }

  // Desconecta do servidor
  void disconnect() {
    if (_stompClient != null && _stompClient!.connected) {
      _stompClient!.deactivate();
      _messageController.close();
      print('Desconectado do servidor STOMP');
    }
  }
}
