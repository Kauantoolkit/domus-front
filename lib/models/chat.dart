import 'user.dart';

class Chat {
  final int id;
  final User otherUser;
  final String urlFotoPerfil;

  Chat({
    required this.id,
    required this.otherUser,
    required this.urlFotoPerfil,
  });

  factory Chat.fromJson(Map<String, dynamic> json) {
    final userJson = json['otherUser'] as Map<String, dynamic>;
    // Tenta pegar a URL do backend, se não existir usa placeholder
    final url =
        userJson['fotoPerfil'] as String? ?? 'https://placehold.co/100x100/png';

    return Chat(
      id: json['chatId'] as int,
      otherUser: User.fromJson(userJson),
      urlFotoPerfil: url,
    );
  }
}
