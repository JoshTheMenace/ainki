import 'package:sqflite/sqflite.dart';

import '../../features/deck/domain/entities/review_log.dart';
import '../database.dart';

/// Data Access Object for ReviewLog operations
class ReviewLogDao {
  final DatabaseProvider _databaseProvider;

  ReviewLogDao({DatabaseProvider? databaseProvider})
      : _databaseProvider = databaseProvider ?? DatabaseProvider();

  Future<Database> get _db => _databaseProvider.database;

  /// Insert a new review log
  Future<int> insert(ReviewLog reviewLog) async {
    final db = await _db;
    final map = reviewLog.toMap();
    // Remove id for autoincrement
    map.remove('id');
    return await db.insert('review_logs', map);
  }

  /// Insert multiple review logs in a batch
  Future<void> insertAll(List<ReviewLog> reviewLogs) async {
    final db = await _db;
    final batch = db.batch();
    for (final log in reviewLogs) {
      final map = log.toMap();
      map.remove('id');
      batch.insert('review_logs', map);
    }
    await batch.commit(noResult: true);
  }

  /// Get a review log by ID
  Future<ReviewLog?> getById(int id) async {
    final db = await _db;
    final maps = await db.query(
      'review_logs',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return ReviewLog.fromMap(maps.first);
  }

  /// Get all review logs for a card
  Future<List<ReviewLog>> getByCardId(int cardId) async {
    final db = await _db;
    final maps = await db.query(
      'review_logs',
      where: 'card_id = ?',
      whereArgs: [cardId],
      orderBy: 'reviewed_at DESC',
    );
    return maps.map((m) => ReviewLog.fromMap(m)).toList();
  }

  /// Get review logs for a date range
  Future<List<ReviewLog>> getByDateRange(DateTime start, DateTime end) async {
    final db = await _db;
    final startMs = start.toUtc().millisecondsSinceEpoch;
    final endMs = end.toUtc().millisecondsSinceEpoch;

    final maps = await db.query(
      'review_logs',
      where: 'reviewed_at >= ? AND reviewed_at <= ?',
      whereArgs: [startMs, endMs],
      orderBy: 'reviewed_at DESC',
    );
    return maps.map((m) => ReviewLog.fromMap(m)).toList();
  }

  /// Get today's review logs
  Future<List<ReviewLog>> getToday() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getByDateRange(startOfDay, endOfDay);
  }

  /// Get review count for today
  Future<int> getTodayCount() async {
    final db = await _db;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toUtc().millisecondsSinceEpoch;
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59).toUtc().millisecondsSinceEpoch;

    final result = await db.rawQuery('''
      SELECT COUNT(*) as count FROM review_logs
      WHERE reviewed_at >= ? AND reviewed_at <= ?
    ''', [startOfDay, endOfDay]);

    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Get the last review for a card
  Future<ReviewLog?> getLastForCard(int cardId) async {
    final db = await _db;
    final maps = await db.query(
      'review_logs',
      where: 'card_id = ?',
      whereArgs: [cardId],
      orderBy: 'reviewed_at DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return ReviewLog.fromMap(maps.first);
  }

  /// Delete review logs for a card
  Future<int> deleteByCardId(int cardId) async {
    final db = await _db;
    return await db.delete(
      'review_logs',
      where: 'card_id = ?',
      whereArgs: [cardId],
    );
  }

  /// Get statistics for a time period
  Future<Map<String, dynamic>> getStats(DateTime start, DateTime end) async {
    final db = await _db;
    final startMs = start.toUtc().millisecondsSinceEpoch;
    final endMs = end.toUtc().millisecondsSinceEpoch;

    // Total reviews
    final totalResult = await db.rawQuery('''
      SELECT COUNT(*) as count FROM review_logs
      WHERE reviewed_at >= ? AND reviewed_at <= ?
    ''', [startMs, endMs]);
    final total = Sqflite.firstIntValue(totalResult) ?? 0;

    // Reviews by rating
    final ratingResult = await db.rawQuery('''
      SELECT rating, COUNT(*) as count FROM review_logs
      WHERE reviewed_at >= ? AND reviewed_at <= ?
      GROUP BY rating
    ''', [startMs, endMs]);

    final byRating = <int, int>{};
    for (final row in ratingResult) {
      byRating[row['rating'] as int] = row['count'] as int;
    }

    // Average answer time
    final avgTimeResult = await db.rawQuery('''
      SELECT AVG(answer_time) as avg FROM review_logs
      WHERE reviewed_at >= ? AND reviewed_at <= ? AND answer_time IS NOT NULL
    ''', [startMs, endMs]);
    final avgTime = avgTimeResult.first['avg'] as double?;

    return {
      'total': total,
      'byRating': byRating,
      'averageAnswerTime': avgTime,
    };
  }
}
