import 'package:equatable/equatable.dart';

/// Represents a note containing field data
class Note extends Equatable {
  /// Unique identifier
  final int id;

  /// Global unique identifier (for syncing)
  final String guid;

  /// Reference to the note type
  final int noteTypeId;

  /// Field values mapped by field name
  final Map<String, String> fields;

  /// Tags associated with this note
  final List<String> tags;

  /// Timestamp when created (seconds since epoch)
  final int createdAt;

  /// Timestamp when last modified (seconds since epoch)
  final int modifiedAt;

  const Note({
    required this.id,
    required this.guid,
    required this.noteTypeId,
    required this.fields,
    this.tags = const [],
    required this.createdAt,
    required this.modifiedAt,
  });

  /// Get a field value by name
  String? getField(String name) => fields[name];

  /// Get the sort field value (first field by default)
  String get sortField {
    if (fields.isEmpty) return '';
    return fields.values.first;
  }

  Note copyWith({
    int? id,
    String? guid,
    int? noteTypeId,
    Map<String, String>? fields,
    List<String>? tags,
    int? createdAt,
    int? modifiedAt,
  }) {
    return Note(
      id: id ?? this.id,
      guid: guid ?? this.guid,
      noteTypeId: noteTypeId ?? this.noteTypeId,
      fields: fields ?? this.fields,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'guid': guid,
      'note_type_id': noteTypeId,
      'fields': fields,
      'tags': tags.join(' '),
      'created_at': createdAt,
      'modified_at': modifiedAt,
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    final tagsString = map['tags'] as String? ?? '';
    return Note(
      id: map['id'] as int,
      guid: map['guid'] as String,
      noteTypeId: map['note_type_id'] as int,
      fields: Map<String, String>.from(map['fields'] as Map),
      tags: tagsString.isEmpty ? [] : tagsString.split(' '),
      createdAt: map['created_at'] as int,
      modifiedAt: map['modified_at'] as int,
    );
  }

  @override
  List<Object?> get props => [
        id,
        guid,
        noteTypeId,
        fields,
        tags,
        createdAt,
        modifiedAt,
      ];
}
