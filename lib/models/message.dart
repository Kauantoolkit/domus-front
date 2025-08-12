// Arquivo: lib/models/message.dart

/// Representa um modelo de mensagem para a aplicação de chat.
///
/// Contém dados como o texto da mensagem, IDs do remetente e do destinatário,
/// carimbo de data/hora e status de leitura.
class Message {
  final String?
  id; // Opcional: ID da mensagem, pode ser usado pelo banco de dados
  final String text;
  final String senderId;
  final String receiverId;
  final DateTime timestamp;
  final bool isRead;

  /// Construtor para criar uma nova instância de `Message`.
  Message({
    this.id,
    required this.text,
    required this.senderId,
    required this.receiverId,
    required this.timestamp,
    this.isRead = false,
  });

  /// Construtor de fábrica para criar uma instância de `Message` a partir de um `Map` (JSON).
  factory Message.fromJson(Map<String, dynamic> json) {
    // CORREÇÃO: Usando o operador '??' para tratar valores nulos.
    // Se o valor do JSON for nulo, usamos uma String vazia.
    return Message(
      id: json['id'] as String?,
      text: json['text'] as String? ?? '', // Trata 'text' como nulo
      senderId: json['senderId'] as String? ?? '', // Trata 'senderId' como nulo
      receiverId:
          json['receiverId'] as String? ?? '', // Trata 'receiverId' como nulo
      // Trata 'timestamp' como nulo e usa a data atual se não existir
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        json['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch,
      ),
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  /// Converte a instância de `Message` em um `Map` (JSON) para armazenamento ou envio.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'text': text,
      'senderId': senderId,
      'receiverId': receiverId,
      // Salva o carimbo de data/hora como milissegundos para fácil armazenamento
      'timestamp': timestamp.millisecondsSinceEpoch,
      'isRead': isRead,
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
  }) {
    return Message(
      id: id ?? this.id,
      text: text ?? this.text,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}
