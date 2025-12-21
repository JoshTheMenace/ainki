import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../features/deck/domain/entities/note.dart';
import '../database.dart';

/// Data Access Object for Note operations
class NoteDao {
  final DatabaseProvider _databaseProvider;

  NoteDao({DatabaseProvider? databaseProvider})
      : _databaseProvider = databaseProvider ?? DatabaseProvider();

  Future<Database> get _db => _databaseProvider.database;

  /// Insert a new note
  Future<int> insert(Note note) async {
    final db = await _db;
    return await db.insert('notes', _toDbMap(note));
  }

  /// Insert multiple notes in a batch
  Future<void> insertAll(List<Note> notes) async {
    final db = await _db;
    final batch = db.batch();
    for (final note in notes) {
      batch.insert('notes', _toDbMap(note));
    }
    await batch.commit(noResult: true);
  }

  /// Get a note by ID
  Future<Note?> getById(int id) async {
    final db = await _db;
    final maps = await db.query(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return _fromDbMap(maps.first);
  }

  /// Get a note by GUID
  Future<Note?> getByGuid(String guid) async {
    final db = await _db;
    final maps = await db.query(
      'notes',
      where: 'guid = ?',
      whereArgs: [guid],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return _fromDbMap(maps.first);
  }

  /// Get all notes
  Future<List<Note>> getAll() async {
    final db = await _db;
    final maps = await db.query('notes');
    return maps.map((m) => _fromDbMap(m)).toList();
  }

  /// Get notes by note type ID
  Future<List<Note>> getByNoteTypeId(int noteTypeId) async {
    final db = await _db;
    final maps = await db.query(
      'notes',
      where: 'note_type_id = ?',
      whereArgs: [noteTypeId],
    );
    return maps.map((m) => _fromDbMap(m)).toList();
  }

  /// Search notes by field content
  Future<List<Note>> search(String query) async {
    final db = await _db;
    final maps = await db.query(
      'notes',
      where: 'fields LIKE ?',
      whereArgs: ['%$query%'],
    );
    return maps.map((m) => _fromDbMap(m)).toList();
  }

  /// Get notes with specific tag
  Future<List<Note>> getByTag(String tag) async {
    final db = await _db;
    final maps = await db.query(
      'notes',
      where: 'tags LIKE ?',
      whereArgs: ['%$tag%'],
    );
    return maps.map((m) => _fromDbMap(m)).toList();
  }

  /// Update a note
  Future<int> update(Note note) async {
    final db = await _db;
    return await db.update(
      'notes',
      _toDbMap(note),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  /// Delete a note by ID
  Future<int> delete(int id) async {
    final db = await _db;
    return await db.delete(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Check if a note with given ID exists
  Future<bool> exists(int id) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT 1 FROM notes WHERE id = ? LIMIT 1',
      [id],
    );
    return result.isNotEmpty;
  }

  /// Check if a note with given GUID exists
  Future<bool> guidExists(String guid) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT 1 FROM notes WHERE guid = ? LIMIT 1',
      [guid],
    );
    return result.isNotEmpty;
  }

  /// Convert Note to database map (JSON encode fields)
  Map<String, dynamic> _toDbMap(Note note) {
    return {
      'id': note.id,
      'guid': note.guid,
      'note_type_id': note.noteTypeId,
      'fields': jsonEncode(note.fields),
      'tags': note.tags.join(' '),
      'created_at': note.createdAt,
      'modified_at': note.modifiedAt,
    };
  }

  /// Convert database map to Note (JSON decode fields)
  Note _fromDbMap(Map<String, dynamic> map) {
    final fieldsJson = jsonDecode(map['fields'] as String) as Map<String, dynamic>;
    final tagsString = map['tags'] as String? ?? '';

    return Note(
      id: map['id'] as int,
      guid: map['guid'] as String,
      noteTypeId: map['note_type_id'] as int,
      fields: Map<String, String>.from(fieldsJson),
      tags: tagsString.isEmpty ? [] : tagsString.split(' '),
      createdAt: map['created_at'] as int,
      modifiedAt: map['modified_at'] as int,
    );
  }
}
