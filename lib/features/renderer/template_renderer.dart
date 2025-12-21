import '../deck/domain/entities/entities.dart';

/// Result of rendering a card
class RenderedCard {
  /// HTML content for the question side
  final String questionHtml;

  /// HTML content for the answer side
  final String answerHtml;

  /// CSS styling
  final String css;

  const RenderedCard({
    required this.questionHtml,
    required this.answerHtml,
    required this.css,
  });
}

/// Renders card templates with note field values
class TemplateRenderer {
  final ClozeProcessor _clozeProcessor = ClozeProcessor();

  /// Render a card using the note and note type
  RenderedCard render({
    required Note note,
    required NoteType noteType,
    required int templateOrdinal,
    int? clozeOrdinal,
  }) {
    if (templateOrdinal >= noteType.templates.length) {
      throw ArgumentError(
        'Template ordinal $templateOrdinal out of range for note type ${noteType.name}',
      );
    }

    final template = noteType.templates[templateOrdinal];

    // For cloze notes, we need to process cloze deletions
    if (noteType.isCloze) {
      return _renderClozeCard(
        note: note,
        noteType: noteType,
        template: template,
        clozeOrdinal: clozeOrdinal ?? 1,
      );
    }

    // Regular card rendering
    String questionHtml = _replaceFields(template.questionFormat, note.fields);
    String answerHtml = _replaceFields(template.answerFormat, note.fields);

    // Handle {{FrontSide}} placeholder in answer
    answerHtml = answerHtml.replaceAll('{{FrontSide}}', questionHtml);

    return RenderedCard(
      questionHtml: questionHtml,
      answerHtml: answerHtml,
      css: noteType.css,
    );
  }

  /// Render a cloze card
  RenderedCard _renderClozeCard({
    required Note note,
    required NoteType noteType,
    required CardTemplate template,
    required int clozeOrdinal,
  }) {
    // Process cloze deletions in field values
    final questionFields = <String, String>{};
    final answerFields = <String, String>{};

    for (final entry in note.fields.entries) {
      questionFields[entry.key] = _clozeProcessor.processQuestion(
        entry.value,
        clozeOrdinal,
      );
      answerFields[entry.key] = _clozeProcessor.processAnswer(
        entry.value,
        clozeOrdinal,
      );
    }

    String questionHtml = _replaceFields(template.questionFormat, questionFields);
    String answerHtml = _replaceFields(template.answerFormat, answerFields);

    // Handle {{FrontSide}} placeholder
    answerHtml = answerHtml.replaceAll('{{FrontSide}}', questionHtml);

    return RenderedCard(
      questionHtml: questionHtml,
      answerHtml: answerHtml,
      css: noteType.css,
    );
  }

  /// Replace {{FieldName}} placeholders with field values
  String _replaceFields(String template, Map<String, String> fields) {
    String result = template;

    // Match {{FieldName}} and {{#FieldName}}/{{/FieldName}} conditionals
    // Simple field replacement
    final fieldPattern = RegExp(r'\{\{([^#/}][^}]*)\}\}');
    result = result.replaceAllMapped(fieldPattern, (match) {
      final fieldName = match.group(1)!.trim();

      // Handle special fields
      if (fieldName == 'FrontSide') {
        return match.group(0)!; // Keep as-is, handled later
      }
      if (fieldName == 'Tags') {
        return ''; // Tags not commonly used in templates
      }
      if (fieldName == 'Type') {
        return ''; // Type field
      }
      if (fieldName == 'Deck') {
        return ''; // Deck name
      }
      if (fieldName == 'Card') {
        return ''; // Card template name
      }

      // Handle hint fields like {{hint:FieldName}}
      if (fieldName.startsWith('hint:')) {
        final actualField = fieldName.substring(5);
        final value = fields[actualField] ?? '';
        if (value.isEmpty) return '';
        return '<a class="hint" href="#" onclick="this.style.display=\'none\';'
            'this.nextSibling.style.display=\'inline\';return false;">Show hint</a>'
            '<span style="display:none">$value</span>';
      }

      // Handle type fields like {{type:FieldName}}
      if (fieldName.startsWith('type:')) {
        // Type answer field - show input box
        return '<input type="text" id="typeans" class="typeans">';
      }

      return fields[fieldName] ?? '';
    });

    // Handle conditional sections {{#FieldName}}...{{/FieldName}}
    result = _processConditionals(result, fields);

    // Handle negative conditionals {{^FieldName}}...{{/FieldName}}
    result = _processNegativeConditionals(result, fields);

    return result;
  }

  /// Process {{#FieldName}}...{{/FieldName}} conditionals
  String _processConditionals(String template, Map<String, String> fields) {
    final pattern = RegExp(r'\{\{#([^}]+)\}\}([\s\S]*?)\{\{/\1\}\}');
    return template.replaceAllMapped(pattern, (match) {
      final fieldName = match.group(1)!;
      final content = match.group(2)!;
      final fieldValue = fields[fieldName] ?? '';

      // Show content only if field is non-empty
      if (fieldValue.isNotEmpty) {
        return content;
      }
      return '';
    });
  }

  /// Process {{^FieldName}}...{{/FieldName}} negative conditionals
  String _processNegativeConditionals(String template, Map<String, String> fields) {
    final pattern = RegExp(r'\{\{\^([^}]+)\}\}([\s\S]*?)\{\{/\1\}\}');
    return template.replaceAllMapped(pattern, (match) {
      final fieldName = match.group(1)!;
      final content = match.group(2)!;
      final fieldValue = fields[fieldName] ?? '';

      // Show content only if field is empty
      if (fieldValue.isEmpty) {
        return content;
      }
      return '';
    });
  }
}

/// Processes cloze deletions in card content
class ClozeProcessor {
  // Pattern for cloze deletion: {{c1::text}} or {{c1::text::hint}}
  static final _clozePattern = RegExp(
    r'\{\{c(\d+)::([^}]*?)(?:::([^}]*?))?\}\}',
  );

  /// Process cloze for question side (hide the answer)
  String processQuestion(String text, int clozeOrdinal) {
    return text.replaceAllMapped(_clozePattern, (match) {
      final ordinal = int.parse(match.group(1)!);
      final hint = match.group(3);

      if (ordinal == clozeOrdinal) {
        // This is the cloze we're testing - show blank or hint
        if (hint != null && hint.isNotEmpty) {
          return '<span class="cloze-blank">[$hint]</span>';
        }
        return '<span class="cloze-blank">[...]</span>';
      } else {
        // Other clozes - show the text
        return match.group(2)!;
      }
    });
  }

  /// Process cloze for answer side (show the answer highlighted)
  String processAnswer(String text, int clozeOrdinal) {
    return text.replaceAllMapped(_clozePattern, (match) {
      final ordinal = int.parse(match.group(1)!);
      final answer = match.group(2)!;

      if (ordinal == clozeOrdinal) {
        // This is the cloze we're testing - show answer highlighted
        return '<span class="cloze-answer">$answer</span>';
      } else {
        // Other clozes - just show the text
        return answer;
      }
    });
  }

  /// Count the number of unique cloze deletions in text
  int countClozes(String text) {
    final ordinals = <int>{};
    for (final match in _clozePattern.allMatches(text)) {
      ordinals.add(int.parse(match.group(1)!));
    }
    return ordinals.length;
  }

  /// Get all cloze ordinals in the text
  Set<int> getClozeOrdinals(String text) {
    final ordinals = <int>{};
    for (final match in _clozePattern.allMatches(text)) {
      ordinals.add(int.parse(match.group(1)!));
    }
    return ordinals;
  }
}

/// Resolves media references in HTML content
class MediaResolver {
  final String Function(String filename) _getMediaPath;

  MediaResolver(this._getMediaPath);

  /// Resolve media references in HTML
  String resolve(String html) {
    // Replace [sound:filename.mp3] with audio element
    html = html.replaceAllMapped(
      RegExp(r'\[sound:([^\]]+)\]'),
      (match) {
        final filename = match.group(1)!;
        final path = _getMediaPath(filename);
        return '<audio controls autoplay><source src="file://$path"></audio>';
      },
    );

    // Replace image src with local paths
    html = html.replaceAllMapped(
      RegExp(r'<img[^>]+src="([^"]+)"'),
      (match) {
        final src = match.group(1)!;
        // If it's already a full path or URL, leave it
        if (src.startsWith('file://') || src.startsWith('http')) {
          return match.group(0)!;
        }
        final path = _getMediaPath(src);
        return match.group(0)!.replaceFirst(src, 'file://$path');
      },
    );

    return html;
  }
}
