import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart';
import 'package:my_new_app/models/message.dart';

class ChatStorageService {
  static final ChatStorageService _instance = ChatStorageService._internal();
  factory ChatStorageService() => _instance;
  ChatStorageService._internal();

  static Database? _database;
  bool _isInitialized = false;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    try {
      final supportDirectory = await getApplicationSupportDirectory();
      final path = join(supportDirectory.path, 'chat_offline.db');

      final db = await openDatabase(
        path,
        version: 2,
        onCreate: _createTables,
        onUpgrade: _upgrade,
      );

      _isInitialized = true;
      return db;
    } catch (e) {
      // É importante garantir que o banco de dados seja fechado em caso de erro.
      // O sqflite/sqflite_ffi já faz isso, mas manter o rethrow é o correto.
      rethrow;
    }
  }

  // CORREÇÃO: Adicionando verificação para coluna existente antes de alterar.
  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    // Lógica para migrar da versão 1 para a versão 2.
    if (oldVersion < 2) {
      // 1. Verificar se a coluna 'sender_id' já existe na tabela 'pending_messages'
      final tableInfo = await db.rawQuery(
        'PRAGMA table_info(pending_messages)',
      );
      final columnExists = tableInfo.any(
        (column) => column['name'] == 'sender_id',
      );

      // 2. Adicionar a coluna APENAS se ela não existir
      if (!columnExists) {
        await db.execute(
          'ALTER TABLE pending_messages ADD COLUMN sender_id TEXT',
        );
      }
    }
    // Se houver futuras migrações (e.g., oldVersion < 3), adicione-as aqui.
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_messages(
        local_id TEXT PRIMARY KEY,
        chat_id INTEGER,
        content TEXT,
        sender_id TEXT,
        timestamp INTEGER,
        retry_count INTEGER DEFAULT 0,
        last_retry INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS chat_messages(
        id INTEGER,
        local_id TEXT PRIMARY KEY,
        chat_id INTEGER,
        content TEXT,
        sender_id TEXT,
        sender_name TEXT,
        receiver_id TEXT,
        timestamp INTEGER,
        status TEXT,
        is_read INTEGER DEFAULT 0,
        url_foto_perfil TEXT
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_chat_messages_chat_id 
      ON chat_messages(chat_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_chat_messages_timestamp 
      ON chat_messages(timestamp)
    ''');
  }

  Future<void> savePendingMessage({
    required String localId,
    required int chatId,
    required String content,
    required DateTime timestamp,
    required String senderId,
  }) async {
    try {
      final db = await database;
      await db.insert('pending_messages', {
        'local_id': localId,
        'chat_id': chatId,
        'content': content,
        'sender_id': senderId,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'retry_count': 0,
        'last_retry': 0,
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getPendingMessages(
    int chatId,
    String senderId,
  ) async {
    try {
      final db = await database;
      return await db.query(
        'pending_messages',
        where: 'chat_id = ? AND sender_id = ?',
        whereArgs: [chatId, senderId],
        orderBy: 'timestamp ASC',
      );
    } catch (e) {
      return [];
    }
  }

  Future<void> removePendingMessage(String localId) async {
    try {
      final db = await database;
      await db.delete(
        'pending_messages',
        where: 'local_id = ?',
        whereArgs: [localId],
      );
    } catch (e) {
      throw Exception('Erro ao remover mensagem pendente: $e');
    }
  }

  Future<void> saveMessage(Message message, int chatId) async {
    try {
      final db = await database;

      await db.insert('chat_messages', {
        'id': message.id ?? -1,
        'local_id': message.localId,
        'chat_id': chatId,
        'content': message.text ?? '',
        'sender_id': message.senderId,
        'sender_name': message.senderName,
        'receiver_id': message.receiverId,
        'timestamp': message.timestamp.millisecondsSinceEpoch,
        'status': message.status ?? 'sent',
        'is_read': message.isRead ? 1 : 0,
        'url_foto_perfil': message.urlFotoPerfil,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      throw Exception('Erro ao salvar mensagem no cache: $e');
    }
  }

  Future<List<Message>> getChatMessages(int chatId) async {
    try {
      final db = await database;

      final results = await db.query(
        'chat_messages',
        where: 'chat_id = ?',
        whereArgs: [chatId],
        orderBy: 'timestamp DESC',
        limit: 100,
      );

      return results
          .map(
            (map) => Message(
              id: map['id'] as int?,
              localId: map['local_id'] as String?,
              text: map['content'] as String?,
              senderId: map['sender_id'] as String,
              senderName: map['sender_name'] as String,
              receiverId: map['receiver_id'] as String,
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                map['timestamp'] as int,
              ),
              status: map['status'] as String?,
              isRead: (map['is_read'] as int) == 1,
              urlFotoPerfil: map['url_foto_perfil'] as String?,
            ),
          )
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Message>> getChatMessagesByUserId(String userId) async {
    try {
      final db = await database;

      final results = await db.query(
        'chat_messages',
        where: 'sender_id = ? OR receiver_id = ?',
        whereArgs: [userId, userId],
        orderBy: 'timestamp DESC',
        limit: 100,
      );

      return results
          .map(
            (map) => Message(
              id: map['id'] as int?,
              localId: map['local_id'] as String?,
              text: map['content'] as String?,
              senderId: map['sender_id'] as String,
              senderName: map['sender_name'] as String,
              receiverId: map['receiver_id'] as String,
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                map['timestamp'] as int,
              ),
              status: map['status'] as String?,
              isRead: (map['is_read'] as int) == 1,
              urlFotoPerfil: map['url_foto_perfil'] as String?,
            ),
          )
          .toList();
    } catch (e) {
      throw Exception('Erro ao buscar mensagens: $e');
    }
  }

  Future<void> updateMessageStatus(String localId, String status) async {
    try {
      final db = await database;
      await db.update(
        'chat_messages',
        {'status': status},
        where: 'local_id = ?',
        whereArgs: [localId],
      );
    } catch (e) {
      throw Exception('Erro ao atualizar status: $e');
    }
  }

  Future<int> getPendingMessagesCount(int chatId) async {
    try {
      final db = await database;
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM pending_messages WHERE chat_id = ?',
        [chatId],
      );
      return result.first['count'] as int;
    } catch (e) {
      return 0;
    }
  }

  Future<void> close() async {
    try {
      if (_database != null) {
        await _database!.close();
        _database = null;
        _isInitialized = false;
      }
    } catch (e) {
      throw Exception('Erro ao fechar banco: $e');
    }
  }
}
