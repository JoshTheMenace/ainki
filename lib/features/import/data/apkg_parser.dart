import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as path;

/// Raw data extracted from an APKG file
class ApkgData {
  /// Path to the extracted collection database
  final String databasePath;

  /// Media filename mappings (numeric key -> original filename)
  final Map<String, String> mediaMapping;

  /// Path to the directory containing extracted media files
  final String mediaDirectory;

  /// Temporary directory where files were extracted
  final String extractedPath;

  const ApkgData({
    required this.databasePath,
    required this.mediaMapping,
    required this.mediaDirectory,
    required this.extractedPath,
  });

  /// Clean up extracted files
  Future<void> cleanup() async {
    try {
      final dir = Directory(extractedPath);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (e) {
      // Ignore cleanup errors
    }
  }
}

/// Exception thrown during APKG parsing
class ApkgParseException implements Exception {
  final String message;
  ApkgParseException(this.message);

  @override
  String toString() => 'ApkgParseException: $message';
}

/// Parser for Anki .apkg files
class ApkgParser {
  /// Extract and parse an APKG file
  ///
  /// Returns [ApkgData] containing paths to extracted files.
  /// The caller is responsible for calling [ApkgData.cleanup] when done.
  Future<ApkgData> parse(String apkgPath) async {
    final file = File(apkgPath);
    if (!await file.exists()) {
      throw ApkgParseException('File not found: $apkgPath');
    }

    // Read the archive
    final bytes = await file.readAsBytes();
    return parseBytes(bytes, path.basename(apkgPath));
  }

  /// Parse APKG from bytes
  Future<ApkgData> parseBytes(Uint8List bytes, String filename) async {
    Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (e) {
      throw ApkgParseException('Failed to decode ZIP archive: $e');
    }

    // Create temporary directory for extraction
    final tempDir = await Directory.systemTemp.createTemp('ainki_import_');
    final extractPath = tempDir.path;

    String? databasePath;
    Map<String, String> mediaMapping = {};

    // Extract files
    for (final file in archive) {
      final filePath = path.join(extractPath, file.name);

      if (file.isFile) {
        final outputFile = File(filePath);
        await outputFile.parent.create(recursive: true);
        await outputFile.writeAsBytes(file.content as List<int>);

        // Identify important files
        if (file.name == 'collection.anki21' || file.name == 'collection.anki2') {
          // Prefer anki21 (newer format) if both exist
          if (databasePath == null || file.name == 'collection.anki21') {
            databasePath = filePath;
          }
        } else if (file.name == 'media') {
          // Parse media mapping
          final content = utf8.decode(file.content as List<int>);
          try {
            final json = jsonDecode(content);
            if (json is Map) {
              mediaMapping = Map<String, String>.from(
                json.map((k, v) => MapEntry(k.toString(), v.toString())),
              );
            }
          } catch (e) {
            // Empty or invalid media file, ignore
          }
        }
      }
    }

    if (databasePath == null) {
      await tempDir.delete(recursive: true);
      throw ApkgParseException(
        'Invalid APKG: no collection database found',
      );
    }

    return ApkgData(
      databasePath: databasePath,
      mediaMapping: mediaMapping,
      mediaDirectory: extractPath,
      extractedPath: extractPath,
    );
  }
}
