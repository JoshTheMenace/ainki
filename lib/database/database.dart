import 'dart:async';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants/app_constants.dart';

/// Singleton database provider
class DatabaseProvider {
  static final DatabaseProvider _instance = DatabaseProvider._internal();
  static Database? _database;

  DatabaseProvider._internal();

  factory DatabaseProvider() => _instance;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, AppConstants.databaseName);

    return await openDatabase(
      path,
      version: AppConstants.databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create decks table
    await db.execute('''
      CREATE TABLE decks (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        created_at INTEGER NOT NULL,
        modified_at INTEGER NOT NULL,
        new_cards_per_day INTEGER DEFAULT 20,
        max_reviews_per_day INTEGER DEFAULT 200
      )
    ''');

    // Create note_types table
    await db.execute('''
      CREATE TABLE note_types (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        fields TEXT NOT NULL,
        templates TEXT NOT NULL,
        css TEXT DEFAULT '',
        is_cloze INTEGER DEFAULT 0
      )
    ''');

    // Create notes table
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY,
        guid TEXT NOT NULL UNIQUE,
        note_type_id INTEGER NOT NULL,
        fields TEXT NOT NULL,
        tags TEXT DEFAULT '',
        created_at INTEGER NOT NULL,
        modified_at INTEGER NOT NULL,
        FOREIGN KEY (note_type_id) REFERENCES note_types(id)
      )
    ''');

    // Create cards table
    await db.execute('''
      CREATE TABLE cards (
        id INTEGER PRIMARY KEY,
        note_id INTEGER NOT NULL,
        deck_id INTEGER NOT NULL,
        template_ordinal INTEGER NOT NULL,
        state INTEGER DEFAULT 0,
        queue INTEGER DEFAULT 0,
        due INTEGER NOT NULL,
        interval INTEGER DEFAULT 0,
        stability REAL DEFAULT 0,
        difficulty REAL DEFAULT 0,
        reps INTEGER DEFAULT 0,
        lapses INTEGER DEFAULT 0,
        last_review INTEGER,
        created_at INTEGER NOT NULL,
        modified_at INTEGER NOT NULL,
        FOREIGN KEY (note_id) REFERENCES notes(id),
        FOREIGN KEY (deck_id) REFERENCES decks(id)
      )
    ''');

    // Create review_logs table
    await db.execute('''
      CREATE TABLE review_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        card_id INTEGER NOT NULL,
        rating INTEGER NOT NULL,
        reviewed_at INTEGER NOT NULL,
        answer_time INTEGER,
        last_interval INTEGER DEFAULT 0,
        new_interval INTEGER DEFAULT 0,
        last_stability REAL,
        new_stability REAL,
        FOREIGN KEY (card_id) REFERENCES cards(id)
      )
    ''');

    // Create media table
    await db.execute('''
      CREATE TABLE media (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        filename TEXT NOT NULL UNIQUE,
        local_path TEXT NOT NULL,
        type INTEGER NOT NULL,
        size INTEGER,
        checksum TEXT
      )
    ''');

    // Create indexes for performance
    await db.execute('CREATE INDEX idx_cards_deck_id ON cards(deck_id)');
    await db.execute('CREATE INDEX idx_cards_note_id ON cards(note_id)');
    await db.execute('CREATE INDEX idx_cards_due ON cards(due)');
    await db.execute('CREATE INDEX idx_cards_state ON cards(state)');
    await db.execute('CREATE INDEX idx_notes_note_type_id ON notes(note_type_id)');
    await db.execute('CREATE INDEX idx_review_logs_card_id ON review_logs(card_id)');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle migrations here in the future
  }

  /// Close the database
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  /// Delete the database (for testing/reset)
  Future<void> deleteDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, AppConstants.databaseName);
    await databaseFactory.deleteDatabase(path);
    _database = null;
  }
}
