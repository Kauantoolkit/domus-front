class User {
  final int id;
  final String nome;
  final String urlFotoPerfil;
  final String? email;
  final List<String> roles;

  User({
    required this.id,
    required this.nome,
    required this.urlFotoPerfil,
    this.email,
    this.roles = const [],
  });

  factory User.fromJson(Map<String, dynamic> json) {
    // trata id que pode vir como int ou string
    final rawId = json['id'];
    final int id = rawId is int ? rawId : int.tryParse(rawId.toString()) ?? 0;

    // pega roles defensivamente (pode vir null ou lista)
    final rolesFromJson =
        (json['roles'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
        <String>[];

    // tenta urlFotoPerfil primeiro, depois fotoPerfil, senão placeholder
    final foto =
        (json['urlFotoPerfil'] as String?) ??
        (json['fotoPerfil'] as String?) ??
        'https://placehold.co/100x100/png';

    return User(
      id: id,
      nome: json['nome'] as String? ?? '',
      urlFotoPerfil: foto,
      email: json['email'] as String?,
      roles: rolesFromJson,
    );
  }

  User copyWith({
    int? id,
    String? nome,
    String? fotoPerfil,
    String? email,
    List<String>? roles,
  }) {
    return User(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      urlFotoPerfil: fotoPerfil ?? this.urlFotoPerfil,
      email: email ?? this.email,
      roles: roles ?? this.roles,
    );
  }

  @override
  String toString() {
    return 'User(id:$id, nome:$nome, foto:$urlFotoPerfil, email:$email, roles:$roles)';
  }
}
