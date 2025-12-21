import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../../database/daos/daos.dart';
import '../../../database/database.dart';
import '../../../features/deck/domain/entities/entities.dart';
import '../data/anki_database_reader.dart';
import '../data/apkg_parser.dart';

/// Result of an import operation
class ImportResult {
  final bool success;
  final String? error;
  final int decksImported;
  final int noteTypesImported;
  final int notesImported;
  final int cardsImported;
  final int mediaFilesImported;

  const ImportResult({
    required this.success,
    this.error,
    this.decksImported = 0,
    this.noteTypesImported = 0,
    this.notesImported = 0,
    this.cardsImported = 0,
    this.mediaFilesImported = 0,
  });

  factory ImportResult.failure(String error) {
    return ImportResult(success: false, error: error);
  }
}

/// Progress callback for import operation
typedef ImportProgressCallback = void Function(String stage, double progress);

/// Service for importing APKG files
class ImportService {
  final ApkgParser _parser;
  final AnkiDatabaseReader _dbReader;
  final DeckDao _deckDao;
  final NoteTypeDao _noteTypeDao;
  final NoteDao _noteDao;
  final CardDao _cardDao;
  final MediaDao _mediaDao;

  ImportService({
    ApkgParser? parser,
    AnkiDatabaseReader? dbReader,
    DeckDao? deckDao,
    NoteTypeDao? noteTypeDao,
    NoteDao? noteDao,
    CardDao? cardDao,
    MediaDao? mediaDao,
  })  : _parser = parser ?? ApkgParser(),
        _dbReader = dbReader ?? AnkiDatabaseReader(),
        _deckDao = deckDao ?? DeckDao(),
        _noteTypeDao = noteTypeDao ?? NoteTypeDao(),
        _noteDao = noteDao ?? NoteDao(),
        _cardDao = cardDao ?? CardDao(),
        _mediaDao = mediaDao ?? MediaDao();

  /// Import an APKG file
  Future<ImportResult> importApkg(
    String filePath, {
    ImportProgressCallback? onProgress,
  }) async {
    ApkgData? apkgData;

    try {
      // Stage 1: Parse APKG
      onProgress?.call('Extracting archive...', 0.1);
      apkgData = await _parser.parse(filePath);

      // Stage 2: Read Anki database
      onProgress?.call('Reading deck data...', 0.2);
      final ankiData = await _dbReader.read(apkgData.databasePath);

      // Stage 3: Import note types
      onProgress?.call('Importing note types...', 0.3);
      int noteTypesImported = 0;
      for (final noteType in ankiData.noteTypes) {
        if (!await _noteTypeDao.exists(noteType.id)) {
          await _noteTypeDao.insert(noteType);
          noteTypesImported++;
        }
      }

      // Stage 4: Import decks
      onProgress?.call('Importing decks...', 0.4);
      int decksImported = 0;
      for (final deck in ankiData.decks) {
        if (!await _deckDao.exists(deck.id)) {
          await _deckDao.insert(deck);
          decksImported++;
        }
      }

      // Stage 5: Import notes
      onProgress?.call('Importing notes...', 0.5);
      int notesImported = 0;
      final notesToInsert = <Note>[];
      for (final note in ankiData.notes) {
        if (!await _noteDao.guidExists(note.guid)) {
          notesToInsert.add(note);
          notesImported++;
        }
      }
      if (notesToInsert.isNotEmpty) {
        await _noteDao.insertAll(notesToInsert);
      }

      // Stage 6: Import cards
      onProgress?.call('Importing cards...', 0.6);
      int cardsImported = 0;
      final cardsToInsert = <FlashCard>[];
      for (final card in ankiData.cards) {
        if (!await _cardDao.exists(card.id)) {
          cardsToInsert.add(card);
          cardsImported++;
        }
      }
      if (cardsToInsert.isNotEmpty) {
        await _cardDao.insertAll(cardsToInsert);
      }

      // Stage 7: Import media files
      onProgress?.call('Importing media files...', 0.8);
      int mediaFilesImported = 0;
      if (apkgData.mediaMapping.isNotEmpty) {
        mediaFilesImported = await _importMediaFiles(
          apkgData.mediaMapping,
          apkgData.mediaDirectory,
        );
      }

      // Cleanup
      onProgress?.call('Finishing up...', 0.95);
      await apkgData.cleanup();

      onProgress?.call('Complete!', 1.0);

      return ImportResult(
        success: true,
        decksImported: decksImported,
        noteTypesImported: noteTypesImported,
        notesImported: notesImported,
        cardsImported: cardsImported,
        mediaFilesImported: mediaFilesImported,
      );
    } catch (e) {
      // Cleanup on error
      await apkgData?.cleanup();
      return ImportResult.failure(e.toString());
    }
  }

  /// Import media files from extracted APKG
  Future<int> _importMediaFiles(
    Map<String, String> mediaMapping,
    String sourceDirectory,
  ) async {
    int imported = 0;

    // Get the app's media directory
    final appDir = await getApplicationDocumentsDirectory();
    final mediaDir = Directory(path.join(appDir.path, 'media'));
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }

    for (final entry in mediaMapping.entries) {
      final numericName = entry.key;
      final originalName = entry.value;

      // Check if already imported
      if (await _mediaDao.exists(originalName)) {
        continue;
      }

      // Find source file
      final sourceFile = File(path.join(sourceDirectory, numericName));
      if (!await sourceFile.exists()) {
        continue;
      }

      // Copy to app media directory
      final destPath = path.join(mediaDir.path, originalName);
      try {
        await sourceFile.copy(destPath);

        // Get file info
        final stat = await File(destPath).stat();

        // Create media record
        final media = Media(
          id: 0, // Will be auto-assigned
          filename: originalName,
          localPath: destPath,
          type: MediaType.fromFilename(originalName),
          size: stat.size,
        );

        await _mediaDao.insert(media);
        imported++;
      } catch (e) {
        // Skip files that fail to copy
        continue;
      }
    }

    return imported;
  }

  /// Get list of all decks that would be imported from an APKG
  Future<List<String>> previewDeckNames(String filePath) async {
    ApkgData? apkgData;
    try {
      apkgData = await _parser.parse(filePath);
      final ankiData = await _dbReader.read(apkgData.databasePath);
      return ankiData.decks.map((d) => d.name).toList();
    } finally {
      await apkgData?.cleanup();
    }
  }
}
