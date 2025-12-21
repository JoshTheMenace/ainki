import 'package:equatable/equatable.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

/// Rating given during review
enum ReviewRating {
  again(1),
  hard(2),
  good(3),
  easy(4);

  final int value;
  const ReviewRating(this.value);

  factory ReviewRating.fromValue(int value) {
    return ReviewRating.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ReviewRating.again,
    );
  }

  /// Convert to FSRS Rating
  fsrs.Rating toFsrs() {
    switch (this) {
      case ReviewRating.again:
        return fsrs.Rating.again;
      case ReviewRating.hard:
        return fsrs.Rating.hard;
      case ReviewRating.good:
        return fsrs.Rating.good;
      case ReviewRating.easy:
        return fsrs.Rating.easy;
    }
  }

  /// Get display text
  String get displayText {
    switch (this) {
      case ReviewRating.again:
        return 'Again';
      case ReviewRating.hard:
        return 'Hard';
      case ReviewRating.good:
        return 'Good';
      case ReviewRating.easy:
        return 'Easy';
    }
  }
}

/// Represents a single review of a card
class ReviewLog extends Equatable {
  /// Unique identifier
  final int id;

  /// Reference to the card reviewed
  final int cardId;

  /// Rating given
  final ReviewRating rating;

  /// Timestamp of the review (milliseconds since epoch UTC)
  final int reviewedAt;

  /// Time taken to answer in milliseconds
  final int? answerTime;

  /// Interval before this review (days)
  final int lastInterval;

  /// Interval after this review (days)
  final int newInterval;

  /// Stability before review
  final double? lastStability;

  /// Stability after review
  final double? newStability;

  const ReviewLog({
    required this.id,
    required this.cardId,
    required this.rating,
    required this.reviewedAt,
    this.answerTime,
    this.lastInterval = 0,
    this.newInterval = 0,
    this.lastStability,
    this.newStability,
  });

  ReviewLog copyWith({
    int? id,
    int? cardId,
    ReviewRating? rating,
    int? reviewedAt,
    int? answerTime,
    int? lastInterval,
    int? newInterval,
    double? lastStability,
    double? newStability,
  }) {
    return ReviewLog(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      rating: rating ?? this.rating,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      answerTime: answerTime ?? this.answerTime,
      lastInterval: lastInterval ?? this.lastInterval,
      newInterval: newInterval ?? this.newInterval,
      lastStability: lastStability ?? this.lastStability,
      newStability: newStability ?? this.newStability,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'card_id': cardId,
      'rating': rating.value,
      'reviewed_at': reviewedAt,
      'answer_time': answerTime,
      'last_interval': lastInterval,
      'new_interval': newInterval,
      'last_stability': lastStability,
      'new_stability': newStability,
    };
  }

  factory ReviewLog.fromMap(Map<String, dynamic> map) {
    return ReviewLog(
      id: map['id'] as int,
      cardId: map['card_id'] as int,
      rating: ReviewRating.fromValue(map['rating'] as int),
      reviewedAt: map['reviewed_at'] as int,
      answerTime: map['answer_time'] as int?,
      lastInterval: map['last_interval'] as int? ?? 0,
      newInterval: map['new_interval'] as int? ?? 0,
      lastStability: (map['last_stability'] as num?)?.toDouble(),
      newStability: (map['new_stability'] as num?)?.toDouble(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        cardId,
        rating,
        reviewedAt,
        answerTime,
        lastInterval,
        newInterval,
        lastStability,
        newStability,
      ];
}
