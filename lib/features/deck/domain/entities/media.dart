import 'package:equatable/equatable.dart';

/// Type of media file
enum MediaType {
  image,
  audio,
  video,
  unknown;

  factory MediaType.fromFilename(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
      case 'svg':
      case 'bmp':
        return MediaType.image;
      case 'mp3':
      case 'wav':
      case 'ogg':
      case 'flac':
      case 'm4a':
      case 'aac':
        return MediaType.audio;
      case 'mp4':
      case 'webm':
      case 'mkv':
      case 'avi':
      case 'mov':
        return MediaType.video;
      default:
        return MediaType.unknown;
    }
  }
}

/// Represents a media file associated with cards
class Media extends Equatable {
  /// Unique identifier
  final int id;

  /// Original filename
  final String filename;

  /// Local path to the file
  final String localPath;

  /// Type of media
  final MediaType type;

  /// File size in bytes
  final int? size;

  /// Checksum for integrity
  final String? checksum;

  const Media({
    required this.id,
    required this.filename,
    required this.localPath,
    required this.type,
    this.size,
    this.checksum,
  });

  Media copyWith({
    int? id,
    String? filename,
    String? localPath,
    MediaType? type,
    int? size,
    String? checksum,
  }) {
    return Media(
      id: id ?? this.id,
      filename: filename ?? this.filename,
      localPath: localPath ?? this.localPath,
      type: type ?? this.type,
      size: size ?? this.size,
      checksum: checksum ?? this.checksum,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'filename': filename,
      'local_path': localPath,
      'type': type.index,
      'size': size,
      'checksum': checksum,
    };
  }

  factory Media.fromMap(Map<String, dynamic> map) {
    return Media(
      id: map['id'] as int,
      filename: map['filename'] as String,
      localPath: map['local_path'] as String,
      type: MediaType.values[map['type'] as int],
      size: map['size'] as int?,
      checksum: map['checksum'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, filename, localPath, type, size, checksum];
}
