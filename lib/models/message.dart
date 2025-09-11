// Arquivo: lib/models/message.dart

/// Representa um modelo de mensagem para a aplicação de chat.
///
/// Este modelo foi aprimorado para suportar tanto mensagens de texto
/// quanto mensagens que contêm uma imagem, além de um campo de status
/// para gerenciar o estado de envio.
class Message {
  final int?
  id; // ✅ ATUALIZADO: Agora é um tipo int, pois é assim que o backend retorna.
  final String? text;
  final String senderId;
  final String senderName;
  final String receiverId;
  final DateTime timestamp;
  final bool isRead;
  final String? urlFotoPerfil;
  final String? localId;
  final String? status; // ✅ NOVO: Adicionado o campo de status da mensagem.

  Message({
    this.id,
    this.text,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.timestamp,
    this.isRead = false,
    this.urlFotoPerfil,
    this.localId,
    this.status, // ✅ Adicionado ao construtor
  });

  /// Construtor de fábrica para criar uma instância de `Message` a partir de um `Map` (JSON).
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as int?, // ✅ ATUALIZADO: Converte para int.
      text: json['conteudo'] as String?,
      urlFotoPerfil: json['fotoPerfil'] as String?,
      senderId: (json['remetenteId'] ?? '0').toString(),
      senderName: json['remetenteNome'] as String? ?? '',
      receiverId: '', // Mantém o valor padrão pois não é retornado pelo backend
      timestamp: json['dataEnvio'] != null
          ? DateTime.parse(json['dataEnvio'])
          : DateTime.now(),
      isRead: false, // Mantém o valor padrão
      localId: json['localId'] as String?,
      status:
          'sent', // ✅ Adicionado o status de "sent" para mensagens recebidas do backend.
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
      'fotoPerfil': urlFotoPerfil,
      // O localId e o status não precisam ser serializados para o servidor
    };
  }

  /// Cria uma cópia da mensagem com propriedades atualizadas.
  Message copyWith({
    int? id, // ✅ ATUALIZADO: O tipo é int.
    String? text,
    String? senderId,
    String? senderName,
    String? receiverId,
    DateTime? timestamp,
    bool? isRead,
    String? urlFotoPerfil,
    String? localId,
    String? status, // ✅ NOVO: Adicionado o campo de status
  }) {
    return Message(
      id: id ?? this.id,
      text: text ?? this.text,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      receiverId: receiverId ?? this.receiverId,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      urlFotoPerfil: urlFotoPerfil ?? this.urlFotoPerfil,
      localId: localId ?? this.localId,
      status: status ?? this.status, // ✅ NOVO: Incluído no método
    );
  }
}
