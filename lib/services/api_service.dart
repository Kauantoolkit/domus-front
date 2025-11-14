// Arquivo: lib/services/api_service.dart

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:my_new_app/models/chat.dart';
import 'package:my_new_app/models/user.dart';
import 'package:my_new_app/models/message.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Classe ApiService para gerenciar o token de autenticação e as chamadas de API
class ApiService extends ChangeNotifier {
  static const String _baseUrl = 'http://localhost:8080/api';
  static const String _webSocketBaseUrl = 'ws://localhost:8080';

  static const String _authTokenKey = 'auth_token';
  static const String _userIdKey = 'user_id';
  static const String _userNameKey = 'user_name'; // ✅ NOVO: Chave para o nome

  final Dio _dio;
  String? _authToken;
  String? _userId;
  String? _userName; // ✅ NOVO: Campo para o nome

  bool _isInitialized = false;

  ApiService() : _dio = Dio() {
    _dio.interceptors.add(
      LogInterceptor(requestBody: true, responseBody: true),
    );
    _initialize();
  }

  Future<void> _initialize() async {
    await _loadAuthData();
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _saveAuthData(
    String? token,
    String? userId,
    String? userName,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (token != null && userId != null && userName != null) {
      await prefs.setString(_authTokenKey, token);
      await prefs.setString(_userIdKey, userId);
      await prefs.setString(_userNameKey, userName);
    } else {
      await prefs.remove(_authTokenKey);
      await prefs.remove(_userIdKey);
      await prefs.remove(_userNameKey);
    }
  }

  Future<void> _loadAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    _authToken = prefs.getString(_authTokenKey);
    _userId = prefs.getString(_userIdKey);
    _userName = prefs.getString(_userNameKey); // ✅ NOVO: Carrega o nome
    notifyListeners();
  }

  void setAuthData(String? token, String? userId, String? userName) {
    _authToken = token;
    _userId = userId;
    _userName = userName; // ✅ NOVO: Define o nome
    _saveAuthData(token, userId, userName);
    notifyListeners();
  }

  String? getAuthToken() => _authToken;
  String? getUserId() => _userId;
  String? getUserName() => _userName; // ✅ NOVO: Retorna o nome

  String getWebSocketUrl() => '$_webSocketBaseUrl/ws';

  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = '$_baseUrl/auth/login';
    final body = {'email': email, 'senha': password};

    try {
      final response = await _dio.post(url, data: body);
      if (response.statusCode == 200) {
        final data = response.data;
        setAuthData(data['token'], data['id'].toString(), data['nome']);
        return data;
      } else {
        throw Exception('Falha na autenticação: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Falha na autenticação: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    }
  }

  Future<void> register(String name, String email, String password) async {
    final url = '$_baseUrl/auth/register';
    final body = {'nome': name, 'email': email, 'senha': password};

    try {
      final response = await _dio.post(url, data: body);
      if (response.statusCode != 201) {
        throw Exception('Falha no registro: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Falha no registro: ${e.response?.data['message'] ?? 'Desconhecido'}',
      );
    }
  }

  Future<List<Chat>> fetchChats() async {
    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/v1/chats';
    try {
      final response = await _dio.get(
        url,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data.map((json) => Chat.fromJson(json)).toList();
      } else {
        throw Exception('Falha ao carregar conversas: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro na requisição: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    }
  }

  Future<Map<String, dynamic>> adicionarContato(
    Map<String, dynamic> contatoData,
  ) async {
    if (!_isInitialized) {
      await _initialize();
    }

    final url = '$_baseUrl/v1/contatos';
    try {
      final response = await _dio.post(
        url,
        data: contatoData,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 201) {
        return response.data;
      } else {
        throw Exception('Falha ao adicionar contato: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro ao adicionar contato: ${e.response?.data?['message'] ?? e.message}',
      );
    }
  }

  Future<List<User>> fetchUsers() async {
    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/users';
    try {
      final response = await _dio.get(
        url,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data.map((json) => User.fromJson(json)).toList();
      } else {
        throw Exception('Falha ao carregar usuários: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro na requisição: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    }
  }

  Future<int?> getOrCreateChatWithUser({required String otherUserId}) async {
    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    try {
      final response = await _dio.get(
        '$_baseUrl/v1/chats/users/$otherUserId',
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = response.data;
        return data['chatId'] as int;
      } else {
        return null;
      }
    } on DioException catch (e) {
      print('Erro ao obter/criar o chat: ${e.response?.data}');
      return null;
    }
  }

  Future<List<Message>> fetchChatMessages(int chatId) async {
    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/v1/chats/$chatId/mensagens';
    try {
      final response = await _dio.get(
        url,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data
            .map((json) => Message.fromJson(json))
            .toList()
            .reversed
            .toList();
      } else {
        throw Exception('Falha ao carregar mensagens: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro na requisição: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    }
  }

  // ✅ NOVO MÉTODO: Agora com parâmetros nomeados e localId.
  Future<Message> sendMessage({
    required int chatId,
    required String messageContent,
    required String localId,
  }) async {
    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/v1/chats/$chatId/mensagens';
    final body = {'conteudo': messageContent, 'localId': localId};
    try {
      final response = await _dio.post(
        url,
        data: body,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 201) {
        final Map<String, dynamic> data = response.data;
        return Message.fromJson(data);
      } else {
        throw Exception('Falha ao enviar mensagem: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro na requisição: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    }
  }

  Future<User> updateUser({
    required int userId,
    String? nome,
    String? email,
    String? fotoBase64,
  }) async {
    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/users/$userId';
    final body = {
      if (nome != null) 'nome': nome,
      if (email != null) 'email': email,
      if (fotoBase64 != null) 'fotoBase64': fotoBase64,
    };

    try {
      final response = await _dio.put(
        url,
        data: body,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return User(
          id: data['id'],
          nome: data['nome'],
          email: data['email'],
          urlFotoPerfil: data['urlFotoPerfil'] ?? '',
          roles: List<String>.from(data['roles'] ?? []),
        );
      } else {
        throw Exception('Falha ao atualizar usuário: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro na atualização: ${e.response?.data ?? 'Desconhecido'}',
      );
    }
  }

  Future<User> fetchCurrentUser() async {
    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/users/me';
    try {
      final response = await _dio.get(
        url,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        return User(
          id: data['id'],
          nome: data['nome'],
          email: data['email'],
          urlFotoPerfil: data['urlFotoPerfil'] ?? '',
          roles: List<String>.from(data['roles'] ?? []),
        );
      } else {
        throw Exception('Falha ao carregar usuário: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro na requisição: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    }
  }

  Future<Map<String, dynamic>?> getContactDetailsByUserId(String userId) async {
    if (!_isInitialized) {
      await _initialize();
    }

    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/v1/contatos/usuario/$userId';
    try {
      final response = await _dio.get(
        url,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      } else {
        return null;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      throw Exception('Falha ao carregar contato: ${e.response?.statusCode}');
    }
  }

  Future<Map<String, dynamic>> updateContact(
    String userId,
    Map<String, dynamic> contactData,
  ) async {
    if (!_isInitialized) {
      await _initialize();
    }

    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/v1/contatos/usuario/$userId';
    try {
      final response = await _dio.put(
        url,
        data: contactData,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        fetchChats();
        return response.data;
      } else {
        throw Exception('Falha ao atualizar contato: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro ao atualizar contato: ${e.response?.data?['message'] ?? e.message}',
      );
    }
  }

  Future<User> fetchUserById(String userId) async {
    if (!_isInitialized) {
      await _initialize();
    }
    if (_authToken == null) {
      throw Exception('Token de autenticação não encontrado.');
    }

    final url = '$_baseUrl/users/$userId'; 
    try {
      final response = await _dio.get(
        url,
        options: Options(headers: {'Authorization': 'Bearer $_authToken'}),
      );

      if (response.statusCode == 200) {
        return User.fromJson(response.data); 
      } else {
        throw Exception('Falha ao carregar usuário: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Erro na requisição ao buscar usuário: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    }
  }
}
