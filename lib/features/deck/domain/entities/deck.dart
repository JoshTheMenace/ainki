import 'package:equatable/equatable.dart';

/// Represents a deck of flashcards
class Deck extends Equatable {
  /// Unique identifier for the deck
  final int id;

  /// Name of the deck (supports hierarchical naming with :: separator)
  final String name;

  /// Optional description of the deck
  final String? description;

  /// Timestamp when the deck was created (seconds since epoch)
  final int createdAt;

  /// Timestamp when the deck was last modified (seconds since epoch)
  final int modifiedAt;

  /// New cards per day limit
  final int newCardsPerDay;

  /// Maximum reviews per day limit
  final int maxReviewsPerDay;

  const Deck({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
    required this.modifiedAt,
    this.newCardsPerDay = 20,
    this.maxReviewsPerDay = 200,
  });

  /// Get the display name (last part of hierarchical name)
  String get displayName {
    final parts = name.split('::');
    return parts.last;
  }

  /// Get parent deck name or null if top-level
  String? get parentName {
    final parts = name.split('::');
    if (parts.length > 1) {
      return parts.sublist(0, parts.length - 1).join('::');
    }
    return null;
  }

  /// Check if this is a subdeck
  bool get isSubdeck => name.contains('::');

  Deck copyWith({
    int? id,
    String? name,
    String? description,
    int? createdAt,
    int? modifiedAt,
    int? newCardsPerDay,
    int? maxReviewsPerDay,
  }) {
    return Deck(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      newCardsPerDay: newCardsPerDay ?? this.newCardsPerDay,
      maxReviewsPerDay: maxReviewsPerDay ?? this.maxReviewsPerDay,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'created_at': createdAt,
      'modified_at': modifiedAt,
      'new_cards_per_day': newCardsPerDay,
      'max_reviews_per_day': maxReviewsPerDay,
    };
  }

  factory Deck.fromMap(Map<String, dynamic> map) {
    return Deck(
      id: map['id'] as int,
      name: map['name'] as String,
      description: map['description'] as String?,
      createdAt: map['created_at'] as int,
      modifiedAt: map['modified_at'] as int,
      newCardsPerDay: map['new_cards_per_day'] as int? ?? 20,
      maxReviewsPerDay: map['max_reviews_per_day'] as int? ?? 200,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        createdAt,
        modifiedAt,
        newCardsPerDay,
        maxReviewsPerDay,
      ];
}

/// Statistics for a deck
class DeckStats extends Equatable {
  final int deckId;
  final int newCount;
  final int learningCount;
  final int reviewCount;
  final int totalCount;

  const DeckStats({
    required this.deckId,
    required this.newCount,
    required this.learningCount,
    required this.reviewCount,
    required this.totalCount,
  });

  /// Total cards due for study today
  int get dueCount => newCount + learningCount + reviewCount;

  @override
  List<Object?> get props => [
        deckId,
        newCount,
        learningCount,
        reviewCount,
        totalCount,
      ];
}
