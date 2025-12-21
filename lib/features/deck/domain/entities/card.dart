import 'package:equatable/equatable.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

/// Card state in the learning process
enum CardState {
  /// New card never studied
  newCard(0),

  /// Card in initial learning
  learning(1),

  /// Card graduated to review
  review(2),

  /// Card being relearned after lapse
  relearning(3);

  final int value;
  const CardState(this.value);

  factory CardState.fromValue(int value) {
    return CardState.values.firstWhere(
      (e) => e.value == value,
      orElse: () => CardState.newCard,
    );
  }

  /// Convert from FSRS State
  factory CardState.fromFsrs(fsrs.State state) {
    switch (state) {
      case fsrs.State.learning:
        return CardState.learning;
      case fsrs.State.review:
        return CardState.review;
      case fsrs.State.relearning:
        return CardState.relearning;
    }
  }
}

/// Queue type for cards
enum CardQueue {
  /// Suspended card
  suspended(-1),

  /// New card
  newCard(0),

  /// Learning card
  learning(1),

  /// Review card
  review(2),

  /// Day learning card (learning spans days)
  dayLearning(3),

  /// Preview card
  preview(4);

  final int value;
  const CardQueue(this.value);

  factory CardQueue.fromValue(int value) {
    return CardQueue.values.firstWhere(
      (e) => e.value == value,
      orElse: () => CardQueue.newCard,
    );
  }
}

/// Represents a single flashcard
class FlashCard extends Equatable {
  /// Unique identifier
  final int id;

  /// Reference to the note this card is generated from
  final int noteId;

  /// Reference to the deck this card belongs to
  final int deckId;

  /// Template ordinal (which template of the note type)
  final int templateOrdinal;

  /// Current state of the card
  final CardState state;

  /// Queue the card is in
  final CardQueue queue;

  /// Due date/time (milliseconds since epoch UTC)
  final int due;

  /// Current interval in days
  final int interval;

  /// FSRS stability value
  final double stability;

  /// FSRS difficulty value
  final double difficulty;

  /// Number of times reviewed
  final int reps;

  /// Number of times lapsed
  final int lapses;

  /// Last review timestamp (milliseconds since epoch UTC)
  final int? lastReview;

  /// Timestamp when created
  final int createdAt;

  /// Timestamp when last modified
  final int modifiedAt;

  const FlashCard({
    required this.id,
    required this.noteId,
    required this.deckId,
    required this.templateOrdinal,
    this.state = CardState.newCard,
    this.queue = CardQueue.newCard,
    required this.due,
    this.interval = 0,
    this.stability = 0,
    this.difficulty = 0,
    this.reps = 0,
    this.lapses = 0,
    this.lastReview,
    required this.createdAt,
    required this.modifiedAt,
  });

  /// Check if the card is new
  bool get isNew => state == CardState.newCard;

  /// Check if the card is due for review
  bool isDue(DateTime now) {
    return due <= now.toUtc().millisecondsSinceEpoch;
  }

  /// Create an FSRS Card from this FlashCard
  fsrs.Card toFsrsCard() {
    final card = fsrs.Card(cardId: id);
    // Note: We need to update the FSRS card state based on our state
    // This is done through the scheduler when reviewing
    return card;
  }

  /// Update this card with FSRS scheduling data
  /// [isLapse] should be true when the user rated "Again" (failed the card)
  FlashCard withFsrsCard(fsrs.Card fsrsCard, DateTime now, {bool isLapse = false}) {
    return copyWith(
      due: fsrsCard.due.millisecondsSinceEpoch,
      stability: fsrsCard.stability ?? 0,
      difficulty: fsrsCard.difficulty ?? 0,
      reps: reps + 1,
      lapses: isLapse ? lapses + 1 : lapses,
      lastReview: now.toUtc().millisecondsSinceEpoch,
      state: CardState.fromFsrs(fsrsCard.state),
      modifiedAt: now.toUtc().millisecondsSinceEpoch,
    );
  }

  FlashCard copyWith({
    int? id,
    int? noteId,
    int? deckId,
    int? templateOrdinal,
    CardState? state,
    CardQueue? queue,
    int? due,
    int? interval,
    double? stability,
    double? difficulty,
    int? reps,
    int? lapses,
    int? lastReview,
    int? createdAt,
    int? modifiedAt,
  }) {
    return FlashCard(
      id: id ?? this.id,
      noteId: noteId ?? this.noteId,
      deckId: deckId ?? this.deckId,
      templateOrdinal: templateOrdinal ?? this.templateOrdinal,
      state: state ?? this.state,
      queue: queue ?? this.queue,
      due: due ?? this.due,
      interval: interval ?? this.interval,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      lastReview: lastReview ?? this.lastReview,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'note_id': noteId,
      'deck_id': deckId,
      'template_ordinal': templateOrdinal,
      'state': state.value,
      'queue': queue.value,
      'due': due,
      'interval': interval,
      'stability': stability,
      'difficulty': difficulty,
      'reps': reps,
      'lapses': lapses,
      'last_review': lastReview,
      'created_at': createdAt,
      'modified_at': modifiedAt,
    };
  }

  factory FlashCard.fromMap(Map<String, dynamic> map) {
    return FlashCard(
      id: map['id'] as int,
      noteId: map['note_id'] as int,
      deckId: map['deck_id'] as int,
      templateOrdinal: map['template_ordinal'] as int,
      state: CardState.fromValue(map['state'] as int? ?? 0),
      queue: CardQueue.fromValue(map['queue'] as int? ?? 0),
      due: map['due'] as int,
      interval: map['interval'] as int? ?? 0,
      stability: (map['stability'] as num?)?.toDouble() ?? 0,
      difficulty: (map['difficulty'] as num?)?.toDouble() ?? 0,
      reps: map['reps'] as int? ?? 0,
      lapses: map['lapses'] as int? ?? 0,
      lastReview: map['last_review'] as int?,
      createdAt: map['created_at'] as int,
      modifiedAt: map['modified_at'] as int,
    );
  }

  @override
  List<Object?> get props => [
        id,
        noteId,
        deckId,
        templateOrdinal,
        state,
        queue,
        due,
        interval,
        stability,
        difficulty,
        reps,
        lapses,
        lastReview,
        createdAt,
        modifiedAt,
      ];
}
