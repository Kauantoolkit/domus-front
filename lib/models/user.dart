class User {
  final int id;
  final String nome;
  final String fotoPerfil;
  final String? email;

  User({
    required this.id,
    required this.nome,
    required this.fotoPerfil,
    this.email,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      nome: json['nome'] as String,
      fotoPerfil:
          json['imagem_url'] as String? ?? 'https://placehold.co/100x100/png',
      email: json['email'] as String?,
    );
  }

  // método copyWith para criar uma cópia com novos valores
  User copyWith({int? id, String? nome, String? fotoPerfil, String? email}) {
    return User(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      fotoPerfil: fotoPerfil ?? this.fotoPerfil,
      email: email ?? this.email,
    );
  }
}
