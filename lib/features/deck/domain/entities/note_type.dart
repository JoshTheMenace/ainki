import 'package:equatable/equatable.dart';

/// Represents a note type (model) that defines the structure of notes
class NoteType extends Equatable {
  /// Unique identifier
  final int id;

  /// Name of the note type
  final String name;

  /// List of field definitions
  final List<FieldDefinition> fields;

  /// List of card templates
  final List<CardTemplate> templates;

  /// CSS styling for cards
  final String css;

  /// Whether this is a cloze-type note
  final bool isCloze;

  const NoteType({
    required this.id,
    required this.name,
    required this.fields,
    required this.templates,
    this.css = '',
    this.isCloze = false,
  });

  NoteType copyWith({
    int? id,
    String? name,
    List<FieldDefinition>? fields,
    List<CardTemplate>? templates,
    String? css,
    bool? isCloze,
  }) {
    return NoteType(
      id: id ?? this.id,
      name: name ?? this.name,
      fields: fields ?? this.fields,
      templates: templates ?? this.templates,
      css: css ?? this.css,
      isCloze: isCloze ?? this.isCloze,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'fields': fields.map((f) => f.toMap()).toList(),
      'templates': templates.map((t) => t.toMap()).toList(),
      'css': css,
      'is_cloze': isCloze ? 1 : 0,
    };
  }

  factory NoteType.fromMap(Map<String, dynamic> map) {
    return NoteType(
      id: map['id'] as int,
      name: map['name'] as String,
      fields: (map['fields'] as List)
          .map((f) => FieldDefinition.fromMap(f as Map<String, dynamic>))
          .toList(),
      templates: (map['templates'] as List)
          .map((t) => CardTemplate.fromMap(t as Map<String, dynamic>))
          .toList(),
      css: map['css'] as String? ?? '',
      isCloze: (map['is_cloze'] as int?) == 1,
    );
  }

  /// Create a basic note type with Front and Back fields
  factory NoteType.basic({int? id}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return NoteType(
      id: id ?? now,
      name: 'Basic',
      fields: [
        const FieldDefinition(name: 'Front', ordinal: 0),
        const FieldDefinition(name: 'Back', ordinal: 1),
      ],
      templates: [
        const CardTemplate(
          name: 'Card 1',
          ordinal: 0,
          questionFormat: '{{Front}}',
          answerFormat: '{{FrontSide}}<hr id="answer">{{Back}}',
        ),
      ],
    );
  }

  /// Create a basic (and reversed) note type
  factory NoteType.basicReversed({int? id}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return NoteType(
      id: id ?? now,
      name: 'Basic (and reversed card)',
      fields: [
        const FieldDefinition(name: 'Front', ordinal: 0),
        const FieldDefinition(name: 'Back', ordinal: 1),
      ],
      templates: [
        const CardTemplate(
          name: 'Card 1',
          ordinal: 0,
          questionFormat: '{{Front}}',
          answerFormat: '{{FrontSide}}<hr id="answer">{{Back}}',
        ),
        const CardTemplate(
          name: 'Card 2',
          ordinal: 1,
          questionFormat: '{{Back}}',
          answerFormat: '{{FrontSide}}<hr id="answer">{{Front}}',
        ),
      ],
    );
  }

  @override
  List<Object?> get props => [id, name, fields, templates, css, isCloze];
}

/// Defines a field within a note type
class FieldDefinition extends Equatable {
  /// Name of the field
  final String name;

  /// Order of the field
  final int ordinal;

  /// Font family for display
  final String fontFamily;

  /// Font size for display
  final int fontSize;

  const FieldDefinition({
    required this.name,
    required this.ordinal,
    this.fontFamily = 'Arial',
    this.fontSize = 20,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'ordinal': ordinal,
      'font_family': fontFamily,
      'font_size': fontSize,
    };
  }

  factory FieldDefinition.fromMap(Map<String, dynamic> map) {
    return FieldDefinition(
      name: map['name'] as String,
      ordinal: map['ordinal'] as int,
      fontFamily: map['font_family'] as String? ?? 'Arial',
      fontSize: map['font_size'] as int? ?? 20,
    );
  }

  @override
  List<Object?> get props => [name, ordinal, fontFamily, fontSize];
}

/// Defines a card template within a note type
class CardTemplate extends Equatable {
  /// Name of the template
  final String name;

  /// Order of the template
  final int ordinal;

  /// HTML template for the question side
  final String questionFormat;

  /// HTML template for the answer side
  final String answerFormat;

  const CardTemplate({
    required this.name,
    required this.ordinal,
    required this.questionFormat,
    required this.answerFormat,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'ordinal': ordinal,
      'question_format': questionFormat,
      'answer_format': answerFormat,
    };
  }

  factory CardTemplate.fromMap(Map<String, dynamic> map) {
    return CardTemplate(
      name: map['name'] as String,
      ordinal: map['ordinal'] as int,
      questionFormat: map['question_format'] as String,
      answerFormat: map['answer_format'] as String,
    );
  }

  @override
  List<Object?> get props => [name, ordinal, questionFormat, answerFormat];
}
