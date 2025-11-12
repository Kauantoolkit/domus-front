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

    final url =
        userJson['fotoPerfil'] as String? ?? 'https://placehold.co/100x100/png';

    return Chat(
      id: json['chatId'] as int,
      otherUser: User.fromJson(userJson),
      urlFotoPerfil: url,
    );
  }

  Chat copyWith({
    int? id,
    User? otherUser,
    String? urlFotoPerfil,
  }) {
    return Chat(
      id: id ?? this.id,
      otherUser: otherUser ?? this.otherUser,
      urlFotoPerfil: urlFotoPerfil ?? this.urlFotoPerfil,
    );
  }
}
