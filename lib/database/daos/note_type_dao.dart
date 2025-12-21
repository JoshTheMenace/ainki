import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../features/deck/domain/entities/note_type.dart';
import '../database.dart';

/// Data Access Object for NoteType operations
class NoteTypeDao {
  final DatabaseProvider _databaseProvider;

  NoteTypeDao({DatabaseProvider? databaseProvider})
      : _databaseProvider = databaseProvider ?? DatabaseProvider();

  Future<Database> get _db => _databaseProvider.database;

  /// Insert a new note type
  Future<int> insert(NoteType noteType) async {
    final db = await _db;
    return await db.insert('note_types', _toDbMap(noteType));
  }

  /// Insert multiple note types in a batch
  Future<void> insertAll(List<NoteType> noteTypes) async {
    final db = await _db;
    final batch = db.batch();
    for (final noteType in noteTypes) {
      batch.insert('note_types', _toDbMap(noteType));
    }
    await batch.commit(noResult: true);
  }

  /// Get a note type by ID
  Future<NoteType?> getById(int id) async {
    final db = await _db;
    final maps = await db.query(
      'note_types',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return _fromDbMap(maps.first);
  }

  /// Get all note types
  Future<List<NoteType>> getAll() async {
    final db = await _db;
    final maps = await db.query('note_types', orderBy: 'name ASC');
    return maps.map((m) => _fromDbMap(m)).toList();
  }

  /// Get a note type by name
  Future<NoteType?> getByName(String name) async {
    final db = await _db;
    final maps = await db.query(
      'note_types',
      where: 'name = ?',
      whereArgs: [name],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return _fromDbMap(maps.first);
  }

  /// Update a note type
  Future<int> update(NoteType noteType) async {
    final db = await _db;
    return await db.update(
      'note_types',
      _toDbMap(noteType),
      where: 'id = ?',
      whereArgs: [noteType.id],
    );
  }

  /// Delete a note type by ID
  Future<int> delete(int id) async {
    final db = await _db;
    return await db.delete(
      'note_types',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Check if a note type with given ID exists
  Future<bool> exists(int id) async {
    final db = await _db;
    final result = await db.rawQuery(
      'SELECT 1 FROM note_types WHERE id = ? LIMIT 1',
      [id],
    );
    return result.isNotEmpty;
  }

  /// Convert NoteType to database map (JSON encode lists)
  Map<String, dynamic> _toDbMap(NoteType noteType) {
    return {
      'id': noteType.id,
      'name': noteType.name,
      'fields': jsonEncode(noteType.fields.map((f) => f.toMap()).toList()),
      'templates': jsonEncode(noteType.templates.map((t) => t.toMap()).toList()),
      'css': noteType.css,
      'is_cloze': noteType.isCloze ? 1 : 0,
    };
  }

  /// Convert database map to NoteType (JSON decode lists)
  NoteType _fromDbMap(Map<String, dynamic> map) {
    final fieldsJson = jsonDecode(map['fields'] as String) as List;
    final templatesJson = jsonDecode(map['templates'] as String) as List;

    return NoteType(
      id: map['id'] as int,
      name: map['name'] as String,
      fields: fieldsJson
          .map((f) => FieldDefinition.fromMap(f as Map<String, dynamic>))
          .toList(),
      templates: templatesJson
          .map((t) => CardTemplate.fromMap(t as Map<String, dynamic>))
          .toList(),
      css: map['css'] as String? ?? '',
      isCloze: (map['is_cloze'] as int?) == 1,
    );
  }
}
