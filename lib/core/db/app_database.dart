import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._init();
  static final AppDatabase instance = AppDatabase._init();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('app.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(
      path,
      version: 11,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
      onOpen: _ensureSchema,
    );
  }

  /// The Drift database (lib/core/db/database.dart) shares this file and
  /// usually creates it first, so neither [_createDB] nor the early upgrade
  /// steps run. Make sure the tables only this class uses exist, and that
  /// documents has the `created_at` column Drift reads.
  Future<void> _ensureSchema(Database db) async {
    await db.execute('''
CREATE TABLE IF NOT EXISTS document_chunks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        documentId INTEGER NOT NULL,
        chunkIndex INTEGER NOT NULL,
        content TEXT NOT NULL,
        embedding TEXT,
        FOREIGN KEY(documentId) REFERENCES documents(id) ON DELETE CASCADE
      )''');
    await db.execute('''
CREATE TABLE IF NOT EXISTS expenses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL,
        vendor TEXT,
        date TEXT,
        category TEXT,
        rawText TEXT,
        createdAt TEXT
      )''');

    final columns = {
      for (final row in await db.rawQuery('PRAGMA table_info(documents)'))
        row['name'] as String,
    };
    if (columns.isEmpty) return;

    // Chunks of documents deleted before deletion cleaned them up.
    await db.execute(
      'DELETE FROM document_chunks '
      'WHERE documentId NOT IN (SELECT id FROM documents)',
    );
    if (!columns.contains('created_at')) {
      await db.execute('ALTER TABLE documents ADD COLUMN created_at TEXT');
      if (columns.contains('createdAt')) {
        await db.execute('UPDATE documents SET created_at = createdAt');
      }
    }
    if (!columns.contains('embedding')) {
      await db.execute('ALTER TABLE documents ADD COLUMN embedding TEXT');
    }
    if (!columns.contains('is_encrypted')) {
      await db.execute(
        'ALTER TABLE documents ADD COLUMN is_encrypted INTEGER DEFAULT 0',
      );
    }
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
CREATE TABLE chat_sessions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        createdAt TEXT
      )''');

      await db.execute('ALTER TABLE messages ADD COLUMN sessionId INTEGER');

      final now = DateTime.now().toIso8601String();
      await db.execute(
        'INSERT INTO chat_sessions (title, createdAt) VALUES ("Default Chat", "$now")',
      );

      await db.execute('UPDATE messages SET sessionId = 1');
    }

    if (oldVersion < 3) {
      await db.execute('''
CREATE TABLE interaction_logs(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userMessage TEXT,
        geminiResponse TEXT,
        executedAction TEXT,
        status TEXT,
        timestamp TEXT
      )''');
    }

    if (oldVersion < 4) {
      await db.execute('ALTER TABLE memories ADD COLUMN embedding TEXT');
    }

    if (oldVersion < 5) {
      await db.execute('''
CREATE TABLE documents(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        folder TEXT,
        tags TEXT,
        original_source TEXT,
        document_type TEXT,
        file_path TEXT,
        createdAt TEXT
      )''');
    }

    if (oldVersion < 6) {
      await db.execute('ALTER TABLE messages ADD COLUMN attachmentPath TEXT');
    }

    if (oldVersion < 7) {
      await db.execute('ALTER TABLE documents ADD COLUMN embedding TEXT');
    }

    if (oldVersion < 8) {
      await db.execute('''
CREATE TABLE document_chunks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        documentId INTEGER NOT NULL,
        chunkIndex INTEGER NOT NULL,
        content TEXT NOT NULL,
        embedding TEXT,
        FOREIGN KEY(documentId) REFERENCES documents(id) ON DELETE CASCADE
      )''');
    }

    if (oldVersion < 9) {
      await db.execute('''
CREATE TABLE IF NOT EXISTS expenses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL,
        vendor TEXT,
        date TEXT,
        category TEXT,
        rawText TEXT,
        createdAt TEXT
      )''');
    }

    if (oldVersion < 10) {
      try {
        await db.execute('ALTER TABLE documents ADD COLUMN createdAt TEXT');
      } catch (_) {}

      await db.execute('''
CREATE TABLE IF NOT EXISTS expenses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL,
        vendor TEXT,
        date TEXT,
        category TEXT,
        rawText TEXT,
        createdAt TEXT
      )''');
    }

    if (oldVersion < 11) {
      try {
        await db.execute(
          'ALTER TABLE documents ADD COLUMN is_encrypted INTEGER DEFAULT 0',
        );
      } catch (_) {}
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
CREATE TABLE users(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT,
      email TEXT
    )''');

    await db.execute('''
CREATE TABLE tasks(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT,
      description TEXT,
      dueDate TEXT,
      completed INTEGER,
      priority TEXT
    )''');

    await db.execute('''
CREATE TABLE reminders(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      taskId INTEGER,
      reminderTime TEXT,
      FOREIGN KEY(taskId) REFERENCES tasks(id)
    )''');

    await db.execute('''
CREATE TABLE notes(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT,
      content TEXT,
      createdAt TEXT
    )''');

    await db.execute('''
CREATE TABLE memories(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      fact TEXT,
      importance REAL,
      createdAt TEXT,
      embedding TEXT
    )''');

    await db.execute('''
CREATE TABLE messages(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      sessionId INTEGER,
      content TEXT,
      isUser INTEGER,
      timestamp TEXT,
      attachmentPath TEXT
    )''');

    await db.execute('''
CREATE TABLE chat_sessions(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT,
      createdAt TEXT
    )''');

    await db.execute('''
CREATE TABLE interaction_logs(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      userMessage TEXT,
      geminiResponse TEXT,
      executedAction TEXT,
      status TEXT,
      timestamp TEXT
    )''');

    await db.execute('''
CREATE TABLE documents(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT,
      folder TEXT,
      tags TEXT,
      original_source TEXT,
      document_type TEXT,
      file_path TEXT,
      createdAt TEXT,
      embedding TEXT,
      is_encrypted INTEGER DEFAULT 0
    )''');

    await db.execute('''
CREATE TABLE document_chunks(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      documentId INTEGER NOT NULL,
      chunkIndex INTEGER NOT NULL,
      content TEXT NOT NULL,
      embedding TEXT,
      FOREIGN KEY(documentId) REFERENCES documents(id) ON DELETE CASCADE
    )''');

    await db.execute('''
CREATE TABLE expenses(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      amount REAL,
      vendor TEXT,
      date TEXT,
      category TEXT,
      rawText TEXT,
      createdAt TEXT
    )''');
  }
}
