import 'user.dart';

// Modelo de dados para o chat, agora com o 'otherUser' incluído.
class Chat {
  final int id;
  final User otherUser;

  // A URL da imagem será a mesma para todos, já que o JSON não a fornece
  final String imageUrl = 'https://placehold.co/100x100/png';

  Chat({required this.id, required this.otherUser});

  factory Chat.fromJson(Map<String, dynamic> json) {
    return Chat(
      id: json['chatId'],
      otherUser: User.fromJson(json['otherUser']),
    );
  }
}
