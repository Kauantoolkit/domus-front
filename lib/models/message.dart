// Arquivo: lib/models/message.dart

/// Representa um modelo de mensagem para a aplicação de chat.
///
/// Este modelo foi aprimorado para suportar tanto mensagens de texto
/// quanto mensagens que contêm uma imagem.
class Message {
  final String? id; // Opcional: ID da mensagem do servidor
  final String? text;
  final String senderId;
  final String senderName;
  final String receiverId;
  final DateTime timestamp;
  final bool isRead;
  final String? imageUrl;
  final String?
  localId; // ✅ NOVO: ID local para identificar mensagens temporárias

  /// Construtor para criar uma nova instância de `Message`.
  Message({
    this.id,
    this.text,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.timestamp,
    this.isRead = false,
    this.imageUrl,
    this.localId, // ✅ NOVO: Adicionado ao construtor
  });

  /// Construtor de fábrica para criar uma instância de `Message` a partir de um `Map` (JSON).
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id']?.toString(),
      text: json['conteudo'] as String?,
      imageUrl: json['imageUrl'] as String?,
      senderId: (json['remetenteId'] ?? '0').toString(),
      senderName: json['remetenteNome'] as String? ?? '',
      receiverId: '', // Mantém o valor padrão pois não é retornado pelo backend
      timestamp: json['dataEnvio'] != null
          ? DateTime.parse(json['dataEnvio'])
          : DateTime.now(),
      isRead: false, // Mantém o valor padrão
      localId: json['localId'] as String?, // ✅ NOVO: Extrai o localId do JSON
    );
  }

  /// Converte a instância de `Message` em um `Map` (JSON) para armazenamento ou envio.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'text': text,
      'senderId': senderId,
      'senderName': senderName,
      'receiverId': receiverId,
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
      'imageUrl': imageUrl,
      // O localId não precisa ser serializado para o servidor, apenas o servidor retorna ele
    };
  }

  /// Cria uma cópia da mensagem com propriedades atualizadas.
  Message copyWith({
    String? id,
    String? text,
    String? senderId,
    String? senderName,
    String? receiverId,
    DateTime? timestamp,
    bool? isRead,
    String? imageUrl,
    String? localId,
  }) {
    return Message(
      id: id ?? this.id,
      text: text ?? this.text,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      receiverId: receiverId ?? this.receiverId,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      imageUrl: imageUrl ?? this.imageUrl,
      localId: localId ?? this.localId,
    );
  }
}
