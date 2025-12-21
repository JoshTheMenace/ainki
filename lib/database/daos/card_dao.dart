import 'package:sqflite/sqflite.dart';

import '../../features/deck/domain/entities/card.dart';
import '../database.dart';

/// Data Access Object for Card operations
class CardDao {
  final DatabaseProvider _databaseProvider;

  CardDao({DatabaseProvider? databaseProvider})
      : _databaseProvider = databaseProvider ?? DatabaseProvider();

  Future<Database> get _db => _databaseProvider.database;

  /// Insert a new card
  Future<int> insert(FlashCard card) async {
    final db = await _db;
    return await db.insert('cards', card.toMap());
  }

  /// Insert multiple cards in a batch
  Future<void> insertAll(List<FlashCard> cards) async {
    final db = await _db;
    final batch = db.batch();
    for (final card in cards) {
      batch.insert('cards', card.toMap());
    }
    await batch.commit(noResult: true);
  }

  /// Get a card by ID
  Future<FlashCard?> getById(int id) async {
    final db = await _db;
    final maps = await db.query(
      'cards',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return FlashCard.fromMap(maps.first);
  }

  /// Get all cards
  Future<List<FlashCard>> getAll() async {
    final db = await _db;
    final maps = await db.query('cards');
    return maps.map((m) => FlashCard.fromMap(m)).toList();
  }

  /// Get cards by deck ID
  Future<List<FlashCard>> getByDeckId(int deckId) async {
    final db = await _db;
    final maps = await db.query(
      'cards',
      where: 'deck_id = ?',
      whereArgs: [deckId],
    );
    return maps.map((m) => FlashCard.fromMap(m)).toList();
  }

  /// Get cards by note ID
  Future<List<FlashCard>> getByNoteId(int noteId) async {
    final db = await _db;
    final maps = await db.query(
      'cards',
      where: 'note_id = ?',
      whereArgs: [noteId],
    );
    return maps.map((m) => FlashCard.fromMap(m)).toList();
  }

  /// Get due cards for a deck (new, learning, and review)
  Future<List<FlashCard>> getDueCards(int deckId, {int? limit}) async {
    final db = await _db;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    final maps = await db.rawQuery('''
      SELECT * FROM cards
      WHERE deck_id = ?
        AND queue >= 0
        AND (
          state = 0
          OR (state IN (1, 3) AND due <= ?)
          OR (state = 2 AND due <= ?)
        )
      ORDER BY
        CASE
          WHEN state IN (1, 3) THEN 0
          WHEN state = 2 THEN 1
          ELSE 2
        END,
        due ASC
      ${limit != null ? 'LIMIT $limit' : ''}
    ''', [deckId, now, now]);

    return maps.map((m) => FlashCard.fromMap(m)).toList();
  }

  /// Get new cards for a deck
  Future<List<FlashCard>> getNewCards(int deckId, {int? limit}) async {
    final db = await _db;
    final maps = await db.query(
      'cards',
      where: 'deck_id = ? AND state = 0 AND queue >= 0',
      whereArgs: [deckId],
      orderBy: 'id ASC',
      limit: limit,
    );
    return maps.map((m) => FlashCard.fromMap(m)).toList();
  }

  /// Get learning cards for a deck
  Future<List<FlashCard>> getLearningCards(int deckId) async {
    final db = await _db;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final maps = await db.query(
      'cards',
      where: 'deck_id = ? AND state IN (1, 3) AND due <= ? AND queue >= 0',
      whereArgs: [deckId, now],
      orderBy: 'due ASC',
    );
    return maps.map((m) => FlashCard.fromMap(m)).toList();
  }

  /// Get review cards for a deck
  Future<List<FlashCard>> getReviewCards(int deckId) async {
    final db = await _db;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final maps = await db.query(
      'cards',
      where: 'deck_id = ? AND state = 2 AND due <= ? AND queue >= 0',
      whereArgs: [deckId, now],
      orderBy: 'due ASC',
    );
    return maps.map((m) => FlashCard.fromMap(m)).toList();
  }

  /// Update a card
  Future<int> update(FlashCard card) async {
    final db = await _db;
    return await db.update(
      'cards',
      card.toMap(),
      where: 'id = ?',
      whereArgs: [card.id],
    );
  }

  /// Delete a card by ID
  Future<int> delete(int id) async {
    final db = await _db;
    return await db.delete(
      'cards',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete all cards for a note
  Future<int> deleteByNoteId(int noteId) async {
    final db = await _db;
    return await db.delete(
      'cards',
      where: 'note_id = ?',
      whereArgs: [noteId],
    );
  }

  /// Delete all cards in a deck
  Future<int> deleteByDeckId(int deckId) async {
    final db = await _db;
    return await db.delete(
      'cards',
      where: 'deck_id = ?',
      whereArgs: [deckId],
    );
  }

  /// Suspend a card
  Future<int> suspend(int id) async {
    final db = await _db;
    return await db.update(
      'cards',
      {'queue': CardQueue.suspended.value},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Unsuspend a card
  Future<int> unsuspend(int id) async {
    final db = await _db;
    final card = await getById(id);
    if (card == null) return 0;

    // Restore queue based on state
    int newQueue;
    switch (card.state) {
      case CardState.newCard:
        newQueue = CardQueue.newCard.value;
        break;
      case CardState.learning:
      case CardState.relearning:
        newQueue = CardQueue.learning.value;
        break;
      case CardState.review:
        newQueue = CardQueue.review.value;
        break;
    }

    return await db.update(
      'cards',
      {'queue': newQueue},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Check if a card with given ID exists
  Future<bool> exists(int id) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT 1 FROM cards WHERE id = ? LIMIT 1',
      [id],
    );
    return result.isNotEmpty;
  }

  /// Count cards in a deck by state
  Future<Map<CardState, int>> countByState(int deckId) async {
    final db = await _db;
    final result = await db.rawQuery('''
      SELECT state, COUNT(*) as count
      FROM cards
      WHERE deck_id = ?
      GROUP BY state
    ''', [deckId]);

    final counts = <CardState, int>{};
    for (final row in result) {
      final state = CardState.fromValue(row['state'] as int);
      counts[state] = row['count'] as int;
    }
    return counts;
  }
}
