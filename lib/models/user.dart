class User {
  final int id;
  final String nome;
  final String imageUrl;

  User({required this.id, required this.nome, required this.imageUrl});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      nome: json['nome'] as String,
      imageUrl:
          json['imagem_url'] as String? ?? 'https://placehold.co/100x100/png',
    );
  }
}
