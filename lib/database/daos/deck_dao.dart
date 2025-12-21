import 'package:sqflite/sqflite.dart';

import '../../features/deck/domain/entities/deck.dart';
import '../database.dart';

/// Data Access Object for Deck operations
class DeckDao {
  final DatabaseProvider _databaseProvider;

  DeckDao({DatabaseProvider? databaseProvider})
      : _databaseProvider = databaseProvider ?? DatabaseProvider();

  Future<Database> get _db => _databaseProvider.database;

  /// Insert a new deck
  Future<int> insert(Deck deck) async {
    final db = await _db;
    return await db.insert('decks', deck.toMap());
  }

  /// Insert multiple decks in a batch
  Future<void> insertAll(List<Deck> decks) async {
    final db = await _db;
    final batch = db.batch();
    for (final deck in decks) {
      batch.insert('decks', deck.toMap());
    }
    await batch.commit(noResult: true);
  }

  /// Get a deck by ID
  Future<Deck?> getById(int id) async {
    final db = await _db;
    final maps = await db.query(
      'decks',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Deck.fromMap(maps.first);
  }

  /// Get all decks
  Future<List<Deck>> getAll() async {
    final db = await _db;
    final maps = await db.query('decks', orderBy: 'name ASC');
    return maps.map((m) => Deck.fromMap(m)).toList();
  }

  /// Get a deck by name
  Future<Deck?> getByName(String name) async {
    final db = await _db;
    final maps = await db.query(
      'decks',
      where: 'name = ?',
      whereArgs: [name],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Deck.fromMap(maps.first);
  }

  /// Update a deck
  Future<int> update(Deck deck) async {
    final db = await _db;
    return await db.update(
      'decks',
      deck.toMap(),
      where: 'id = ?',
      whereArgs: [deck.id],
    );
  }

  /// Delete a deck by ID
  Future<int> delete(int id) async {
    final db = await _db;
    return await db.delete(
      'decks',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Get deck statistics
  Future<DeckStats> getStats(int deckId) async {
    final db = await _db;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    // Count new cards
    final newResult = await db.rawQuery('''
      SELECT COUNT(*) as count FROM cards
      WHERE deck_id = ? AND state = 0
    ''', [deckId]);
    final newCount = Sqflite.firstIntValue(newResult) ?? 0;

    // Count learning cards (state 1 or 3, due now)
    final learningResult = await db.rawQuery('''
      SELECT COUNT(*) as count FROM cards
      WHERE deck_id = ? AND (state = 1 OR state = 3) AND due <= ?
    ''', [deckId, now]);
    final learningCount = Sqflite.firstIntValue(learningResult) ?? 0;

    // Count review cards (state 2, due today)
    final todayEnd = DateTime.now().toUtc();
    final todayEndMs = DateTime(todayEnd.year, todayEnd.month, todayEnd.day, 23, 59, 59)
        .toUtc()
        .millisecondsSinceEpoch;
    final reviewResult = await db.rawQuery('''
      SELECT COUNT(*) as count FROM cards
      WHERE deck_id = ? AND state = 2 AND due <= ?
    ''', [deckId, todayEndMs]);
    final reviewCount = Sqflite.firstIntValue(reviewResult) ?? 0;

    // Count total cards
    final totalResult = await db.rawQuery('''
      SELECT COUNT(*) as count FROM cards WHERE deck_id = ?
    ''', [deckId]);
    final totalCount = Sqflite.firstIntValue(totalResult) ?? 0;

    return DeckStats(
      deckId: deckId,
      newCount: newCount,
      learningCount: learningCount,
      reviewCount: reviewCount,
      totalCount: totalCount,
    );
  }

  /// Check if a deck with given ID exists
  Future<bool> exists(int id) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT 1 FROM decks WHERE id = ? LIMIT 1',
      [id],
    );
    return result.isNotEmpty;
  }
}
