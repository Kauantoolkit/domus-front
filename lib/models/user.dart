class User {
  final int id;
  final String nome;
  final String imageUrl;
  final String? email; // pode ser opcional

  User({
    required this.id,
    required this.nome,
    required this.imageUrl,
    this.email,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      nome: json['nome'] as String,
      imageUrl:
          json['imagem_url'] as String? ?? 'https://placehold.co/100x100/png',
      email: json['email'] as String?, // se existir no retorno da API
    );
  }
}
