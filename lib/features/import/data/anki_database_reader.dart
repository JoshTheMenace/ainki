import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../../core/constants/app_constants.dart';
import '../../../features/deck/domain/entities/entities.dart';

/// Raw data read from Anki's SQLite database
class AnkiCollectionData {
  final List<Deck> decks;
  final List<NoteType> noteTypes;
  final List<Note> notes;
  final List<FlashCard> cards;

  const AnkiCollectionData({
    required this.decks,
    required this.noteTypes,
    required this.notes,
    required this.cards,
  });
}

/// Reads data from Anki's collection database
class AnkiDatabaseReader {
  /// Read all data from an Anki collection database
  Future<AnkiCollectionData> read(String databasePath) async {
    final db = await openDatabase(databasePath, readOnly: true);

    try {
      // Read collection metadata (models and decks are stored as JSON in 'col' table)
      final colResult = await db.query('col', limit: 1);
      if (colResult.isEmpty) {
        throw Exception('Invalid Anki database: no collection data');
      }

      final colRow = colResult.first;

      // Parse decks
      final decksJson = jsonDecode(colRow['decks'] as String) as Map<String, dynamic>;
      final decks = _parseDecks(decksJson);

      // Parse models (note types)
      final modelsJson = jsonDecode(colRow['models'] as String) as Map<String, dynamic>;
      final noteTypes = _parseNoteTypes(modelsJson);

      // Create a map for quick note type lookup
      final noteTypeMap = {for (var nt in noteTypes) nt.id: nt};

      // Read notes
      final notesResult = await db.query('notes');
      final notes = _parseNotes(notesResult, noteTypeMap);

      // Read cards
      final cardsResult = await db.query('cards');
      final cards = _parseCards(cardsResult);

      return AnkiCollectionData(
        decks: decks,
        noteTypes: noteTypes,
        notes: notes,
        cards: cards,
      );
    } finally {
      await db.close();
    }
  }

  List<Deck> _parseDecks(Map<String, dynamic> decksJson) {
    final decks = <Deck>[];

    for (final entry in decksJson.entries) {
      final deckId = int.parse(entry.key);
      final deckData = entry.value as Map<String, dynamic>;

      // Skip the default deck if empty (id=1)
      final name = deckData['name'] as String;

      decks.add(Deck(
        id: deckId,
        name: name,
        description: deckData['desc'] as String?,
        createdAt: (deckData['id'] as int?) ?? DateTime.now().millisecondsSinceEpoch ~/ 1000,
        modifiedAt: (deckData['mod'] as int?) ?? DateTime.now().millisecondsSinceEpoch ~/ 1000,
      ));
    }

    return decks;
  }

  List<NoteType> _parseNoteTypes(Map<String, dynamic> modelsJson) {
    final noteTypes = <NoteType>[];

    for (final entry in modelsJson.entries) {
      final modelId = int.parse(entry.key);
      final modelData = entry.value as Map<String, dynamic>;

      // Parse fields
      final fieldsData = modelData['flds'] as List;
      final fields = <FieldDefinition>[];
      for (var i = 0; i < fieldsData.length; i++) {
        final fieldData = fieldsData[i] as Map<String, dynamic>;
        fields.add(FieldDefinition(
          name: fieldData['name'] as String,
          ordinal: fieldData['ord'] as int? ?? i,
          fontFamily: fieldData['font'] as String? ?? 'Arial',
          fontSize: fieldData['size'] as int? ?? 20,
        ));
      }

      // Parse templates
      final templatesData = modelData['tmpls'] as List;
      final templates = <CardTemplate>[];
      for (var i = 0; i < templatesData.length; i++) {
        final tmplData = templatesData[i] as Map<String, dynamic>;
        templates.add(CardTemplate(
          name: tmplData['name'] as String,
          ordinal: tmplData['ord'] as int? ?? i,
          questionFormat: tmplData['qfmt'] as String? ?? '',
          answerFormat: tmplData['afmt'] as String? ?? '',
        ));
      }

      // Check if cloze type
      final isCloze = (modelData['type'] as int?) == 1;

      noteTypes.add(NoteType(
        id: modelId,
        name: modelData['name'] as String,
        fields: fields,
        templates: templates,
        css: modelData['css'] as String? ?? '',
        isCloze: isCloze,
      ));
    }

    return noteTypes;
  }

  List<Note> _parseNotes(
    List<Map<String, dynamic>> notesResult,
    Map<int, NoteType> noteTypeMap,
  ) {
    final notes = <Note>[];

    for (final row in notesResult) {
      final noteTypeId = row['mid'] as int;
      final noteType = noteTypeMap[noteTypeId];

      if (noteType == null) {
        // Skip notes with unknown note type
        continue;
      }

      // Parse fields (separated by ASCII 31)
      final fieldsString = row['flds'] as String;
      final fieldValues = fieldsString.split(AppConstants.fieldSeparator);

      // Map field values to field names
      final fieldsMap = <String, String>{};
      for (var i = 0; i < noteType.fields.length && i < fieldValues.length; i++) {
        fieldsMap[noteType.fields[i].name] = fieldValues[i];
      }

      // Parse tags
      final tagsString = row['tags'] as String? ?? '';
      final tags = tagsString.trim().isEmpty
          ? <String>[]
          : tagsString.trim().split(' ').where((t) => t.isNotEmpty).toList();

      notes.add(Note(
        id: row['id'] as int,
        guid: row['guid'] as String,
        noteTypeId: noteTypeId,
        fields: fieldsMap,
        tags: tags,
        createdAt: row['id'] as int, // Anki uses id as timestamp
        modifiedAt: row['mod'] as int,
      ));
    }

    return notes;
  }

  List<FlashCard> _parseCards(List<Map<String, dynamic>> cardsResult) {
    final cards = <FlashCard>[];
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    for (final row in cardsResult) {
      // Anki card types: 0=new, 1=learning, 2=review, 3=relearning
      final ankiType = row['type'] as int? ?? 0;
      CardState state;
      switch (ankiType) {
        case 0:
          state = CardState.newCard;
          break;
        case 1:
          state = CardState.learning;
          break;
        case 2:
          state = CardState.review;
          break;
        case 3:
          state = CardState.relearning;
          break;
        default:
          state = CardState.newCard;
      }

      // Anki queue: -1=suspended, 0=new, 1=learning, 2=review, 3=day-learn, 4=preview
      final ankiQueue = row['queue'] as int? ?? 0;
      CardQueue queue;
      switch (ankiQueue) {
        case -1:
          queue = CardQueue.suspended;
          break;
        case 0:
          queue = CardQueue.newCard;
          break;
        case 1:
          queue = CardQueue.learning;
          break;
        case 2:
          queue = CardQueue.review;
          break;
        case 3:
          queue = CardQueue.dayLearning;
          break;
        case 4:
          queue = CardQueue.preview;
          break;
        default:
          queue = CardQueue.newCard;
      }

      // For imported cards, reset scheduling to start fresh with FSRS
      // Set all cards as new so they go through our FSRS scheduler
      cards.add(FlashCard(
        id: row['id'] as int,
        noteId: row['nid'] as int,
        deckId: row['did'] as int,
        templateOrdinal: row['ord'] as int? ?? 0,
        state: CardState.newCard, // Reset to new for FSRS
        queue: CardQueue.newCard, // Reset queue
        due: now, // Due immediately
        interval: 0,
        stability: 0,
        difficulty: 0,
        reps: 0,
        lapses: 0,
        lastReview: null,
        createdAt: row['id'] as int,
        modifiedAt: row['mod'] as int? ?? now,
      ));
    }

    return cards;
  }
}
