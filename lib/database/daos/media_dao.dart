import 'package:sqflite/sqflite.dart';

import '../../features/deck/domain/entities/media.dart';
import '../database.dart';

/// Data Access Object for Media operations
class MediaDao {
  final DatabaseProvider _databaseProvider;

  MediaDao({DatabaseProvider? databaseProvider})
      : _databaseProvider = databaseProvider ?? DatabaseProvider();

  Future<Database> get _db => _databaseProvider.database;

  /// Insert a new media file
  Future<int> insert(Media media) async {
    final db = await _db;
    final map = media.toMap();
    map.remove('id'); // Auto-increment
    return await db.insert('media', map);
  }

  /// Insert multiple media files in a batch
  Future<void> insertAll(List<Media> mediaList) async {
    final db = await _db;
    final batch = db.batch();
    for (final media in mediaList) {
      final map = media.toMap();
      map.remove('id');
      batch.insert('media', map);
    }
    await batch.commit(noResult: true);
  }

  /// Get a media file by ID
  Future<Media?> getById(int id) async {
    final db = await _db;
    final maps = await db.query(
      'media',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Media.fromMap(maps.first);
  }

  /// Get a media file by filename
  Future<Media?> getByFilename(String filename) async {
    final db = await _db;
    final maps = await db.query(
      'media',
      where: 'filename = ?',
      whereArgs: [filename],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Media.fromMap(maps.first);
  }

  /// Get all media files
  Future<List<Media>> getAll() async {
    final db = await _db;
    final maps = await db.query('media');
    return maps.map((m) => Media.fromMap(m)).toList();
  }

  /// Get media files by type
  Future<List<Media>> getByType(MediaType type) async {
    final db = await _db;
    final maps = await db.query(
      'media',
      where: 'type = ?',
      whereArgs: [type.index],
    );
    return maps.map((m) => Media.fromMap(m)).toList();
  }

  /// Update a media file
  Future<int> update(Media media) async {
    final db = await _db;
    return await db.update(
      'media',
      media.toMap(),
      where: 'id = ?',
      whereArgs: [media.id],
    );
  }

  /// Delete a media file by ID
  Future<int> delete(int id) async {
    final db = await _db;
    return await db.delete(
      'media',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Delete a media file by filename
  Future<int> deleteByFilename(String filename) async {
    final db = await _db;
    return await db.delete(
      'media',
      where: 'filename = ?',
      whereArgs: [filename],
    );
  }

  /// Check if a media file with given filename exists
  Future<bool> exists(String filename) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT 1 FROM media WHERE filename = ? LIMIT 1',
      [filename],
    );
    return result.isNotEmpty;
  }

  /// Get local path for a filename
  Future<String?> getLocalPath(String filename) async {
    final media = await getByFilename(filename);
    return media?.localPath;
  }
}
