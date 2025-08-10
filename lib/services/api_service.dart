import 'dart:convert';
import 'package:dio/dio.dart'; // Importe o pacote dio

class LoginResponse {
  final String token;
  // Outros campos da resposta de login, se houver
  LoginResponse({required this.token});
}

class ApiService {
  static const String _baseUrl = 'http://localhost:8080/api/auth';
  final Dio _dio;
  String? _authToken;

  ApiService() : _dio = Dio() {
    // Adicione o LogInterceptor para imprimir detalhes da requisição e resposta
    // Isso fornece uma visão global de todas as chamadas HTTP
    _dio.interceptors.add(
      LogInterceptor(
        requestBody: true, // Imprime o corpo da requisição
        responseBody: true, // Imprime o corpo da resposta
      ),
    );
  }

  // Define o token após o login
  void setAuthToken(String token) {
    _authToken = token;
  }

  // Obtém o token para usar em requisições autenticadas
  String? getAuthToken() {
    return _authToken;
  }

  Future<LoginResponse> login(String email, String password) async {
    final url = '$_baseUrl/login';
    final body = {
      'email': email, // O campo 'email' é esperado pelo backend
      'senha': password, // O campo 'senha' é esperado pelo backend
    };

    try {
      final response = await _dio.post(url, data: body);

      if (response.statusCode == 200) {
        final data = response.data;
        return LoginResponse(token: data['token']);
      } else {
        throw Exception('Falha na autenticação: ${response.statusCode}');
      }
    } on DioException catch (e) {
      // Dio lança DioException para erros HTTP
      throw Exception(
        'Falha na autenticação: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    } catch (e) {
      throw Exception('Erro ao tentar conectar com o servidor: $e');
    }
  }

  Future<void> register(String name, String email, String password) async {
    final url = '$_baseUrl/register';
    final body = {
      'nome': name, // O campo 'nome' é esperado pelo backend
      'email': email, // O campo 'email' é esperado pelo backend
      'senha': password, // O campo 'senha' é esperado pelo backend
    };

    try {
      final response = await _dio.post(url, data: body);

      if (response.statusCode != 201) {
        throw Exception('Falha no registro: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception(
        'Falha no registro: ${e.response?.statusCode ?? 'Desconhecido'}',
      );
    } catch (e) {
      throw Exception('Erro ao tentar conectar com o servidor: $e');
    }
  }
}
