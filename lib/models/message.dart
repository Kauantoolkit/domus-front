// Arquivo: lib/models/message.dart

/// Representa um modelo de mensagem para a aplicação de chat.
///
/// Este modelo foi aprimorado para suportar tanto mensagens de texto
/// quanto mensagens que contêm uma imagem.
class Message {
  final String? id; // Opcional: ID da mensagem
  // ✅ CORREÇÃO: O campo 'text' agora é String?, permitindo valores nulos.
  final String? text;
  final String senderId;
  final String receiverId;
  final DateTime timestamp;
  final bool isRead;
  // ✅ ADICIONADO: Campo para armazenar o URL da imagem. É String? para ser opcional.
  final String? imageUrl;

  /// Construtor para criar uma nova instância de `Message`.
  Message({
    this.id,
    this.text,
    required this.senderId,
    required this.receiverId,
    required this.timestamp,
    this.isRead = false,
    this.imageUrl, // Adicionado ao construtor
  });

  /// Construtor de fábrica para criar uma instância de `Message` a partir de um `Map` (JSON).
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id']?.toString(),
      // ✅ CORREÇÃO: Usa 'as String?' para lidar com valores nulos.
      // A chave do back-end é 'conteudo'.
      text: json['conteudo'] as String?,
      // ✅ ADICIONADO: Mapeia o campo 'imageUrl' do back-end.
      // Assumindo que a chave no JSON é 'imageUrl' ou similar.
      // Se a chave for diferente, você precisará ajustá-la aqui.
      imageUrl: json['imageUrl'] as String?,
      // A chave do back-end é 'remetenteId'.
      senderId: json['remetenteId'].toString(),
      // Como o back-end não retorna 'receiverId', mantemos o valor padrão.
      receiverId: '',
      // A chave do back-end é 'dataEnvio'.
      timestamp: DateTime.parse(json['dataEnvio']),
      // Como o back-end não retorna 'isRead', mantemos o valor padrão.
      isRead: false,
    );
  }

  /// Converte a instância de `Message` em um `Map` (JSON) para armazenamento ou envio.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'text': text,
      // ✅ CORREÇÃO: Não usamos mais 'sender.toJson()', apenas 'senderId'.
      'senderId': senderId,
      'receiverId': receiverId,
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
      'imageUrl': imageUrl, // Adicionado ao JSON
    };
  }

  /// Cria uma cópia da mensagem com propriedades atualizadas.
  Message copyWith({
    String? id,
    String? text,
    String? senderId,
    String? receiverId,
    DateTime? timestamp,
    bool? isRead,
    String? imageUrl,
  }) {
    return Message(
      id: id ?? this.id,
      text: text ?? this.text,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      imageUrl: imageUrl ?? this.imageUrl, // Adicionado ao copyWith
    );
  }
}
