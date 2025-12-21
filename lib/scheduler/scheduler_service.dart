import 'package:fsrs/fsrs.dart' as fsrs;

import '../features/deck/domain/entities/card.dart';
import '../features/deck/domain/entities/review_log.dart';

/// Result of scheduling a card review
class SchedulingResult {
  final FlashCard card;
  final ReviewLog reviewLog;
  final Duration nextInterval;

  const SchedulingResult({
    required this.card,
    required this.reviewLog,
    required this.nextInterval,
  });
}

/// Preview of what intervals each rating would give
class SchedulingPreview {
  final Duration againInterval;
  final Duration hardInterval;
  final Duration goodInterval;
  final Duration easyInterval;

  const SchedulingPreview({
    required this.againInterval,
    required this.hardInterval,
    required this.goodInterval,
    required this.easyInterval,
  });

  /// Get interval for a specific rating
  Duration getInterval(ReviewRating rating) {
    switch (rating) {
      case ReviewRating.again:
        return againInterval;
      case ReviewRating.hard:
        return hardInterval;
      case ReviewRating.good:
        return goodInterval;
      case ReviewRating.easy:
        return easyInterval;
    }
  }

  /// Get human-readable interval string
  static String formatInterval(Duration duration) {
    if (duration.inDays > 0) {
      final days = duration.inDays;
      if (days >= 365) {
        final years = (days / 365).round();
        return '${years}y';
      } else if (days >= 30) {
        final months = (days / 30).round();
        return '${months}mo';
      }
      return '${days}d';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m';
    } else {
      return '<1m';
    }
  }
}

/// Service for FSRS-based card scheduling
class SchedulerService {
  final fsrs.Scheduler _scheduler;

  SchedulerService({
    double desiredRetention = 0.9,
    List<Duration>? learningSteps,
    List<Duration>? relearningSteps,
    int maximumInterval = 36500,
    bool enableFuzzing = true,
  }) : _scheduler = fsrs.Scheduler(
          desiredRetention: desiredRetention,
          learningSteps: learningSteps ?? [
            const Duration(minutes: 1),
            const Duration(minutes: 10),
          ],
          relearningSteps: relearningSteps ?? [
            const Duration(minutes: 10),
          ],
          maximumInterval: maximumInterval,
          enableFuzzing: enableFuzzing,
        );

  /// Create from existing scheduler configuration
  SchedulerService.fromScheduler(this._scheduler);

  /// Review a card with the given rating
  SchedulingResult reviewCard(FlashCard card, ReviewRating rating, {DateTime? now}) {
    final reviewTime = (now ?? DateTime.now()).toUtc();

    // Create FSRS card from our card
    final fsrsCard = _createFsrsCard(card);

    // Get the rating result
    final result = _scheduler.reviewCard(fsrsCard, rating.toFsrs());
    final updatedFsrsCard = result.card;
    final fsrsLog = result.reviewLog;

    // Calculate interval
    final nextDue = updatedFsrsCard.due;
    final interval = nextDue.difference(reviewTime);

    // Determine new state based on FSRS state
    final newState = CardState.fromFsrs(updatedFsrsCard.state);

    // Determine new queue
    CardQueue newQueue;
    switch (newState) {
      case CardState.newCard:
        newQueue = CardQueue.newCard;
        break;
      case CardState.learning:
      case CardState.relearning:
        newQueue = CardQueue.learning;
        break;
      case CardState.review:
        newQueue = CardQueue.review;
        break;
    }

    // Create updated card
    final isLapse = rating == ReviewRating.again;
    final updatedCard = card.copyWith(
      state: newState,
      queue: newQueue,
      due: nextDue.millisecondsSinceEpoch,
      interval: interval.inDays,
      stability: updatedFsrsCard.stability ?? 0,
      difficulty: updatedFsrsCard.difficulty ?? 0,
      reps: card.reps + 1,
      lapses: isLapse ? card.lapses + 1 : card.lapses,
      lastReview: reviewTime.millisecondsSinceEpoch,
      modifiedAt: reviewTime.millisecondsSinceEpoch,
    );

    // Create review log
    final reviewLog = ReviewLog(
      id: 0, // Will be set by database
      cardId: card.id,
      rating: rating,
      reviewedAt: reviewTime.millisecondsSinceEpoch,
      lastInterval: card.interval,
      newInterval: interval.inDays,
      lastStability: card.stability,
      newStability: updatedFsrsCard.stability,
    );

    return SchedulingResult(
      card: updatedCard,
      reviewLog: reviewLog,
      nextInterval: interval,
    );
  }

  /// Get a preview of intervals for each rating
  SchedulingPreview getSchedulingPreview(FlashCard card, {DateTime? now}) {
    final reviewTime = (now ?? DateTime.now()).toUtc();
    final fsrsCard = _createFsrsCard(card);

    // Get intervals for each rating
    final againResult = _scheduler.reviewCard(fsrsCard, fsrs.Rating.again);
    final hardResult = _scheduler.reviewCard(fsrsCard, fsrs.Rating.hard);
    final goodResult = _scheduler.reviewCard(fsrsCard, fsrs.Rating.good);
    final easyResult = _scheduler.reviewCard(fsrsCard, fsrs.Rating.easy);

    return SchedulingPreview(
      againInterval: againResult.card.due.difference(reviewTime),
      hardInterval: hardResult.card.due.difference(reviewTime),
      goodInterval: goodResult.card.due.difference(reviewTime),
      easyInterval: easyResult.card.due.difference(reviewTime),
    );
  }

  /// Get the current retrievability (probability of recall) for a card
  double getRetrievability(FlashCard card, {DateTime? now}) {
    if (card.isNew) return 0.0;

    final fsrsCard = _createFsrsCard(card);
    return _scheduler.getCardRetrievability(fsrsCard);
  }

  /// Check if a card is due for review
  bool isDue(FlashCard card, {DateTime? now}) {
    final checkTime = (now ?? DateTime.now()).toUtc();
    return card.due <= checkTime.millisecondsSinceEpoch;
  }

  /// Create an FSRS card from our FlashCard
  fsrs.Card _createFsrsCard(FlashCard card) {
    final fsrsCard = fsrs.Card(cardId: card.id);

    // If it's a new card, return the default
    if (card.isNew) {
      return fsrsCard;
    }

    // Otherwise we need to reconstruct the FSRS card state
    // This is a bit tricky because FSRS stores state internally
    // We'll create a new card and simulate reviews to get to the current state
    // For now, we create a card with the current properties

    // Note: The FSRS package's Card class has read-only properties after creation
    // We need to use the fromMap/toMap methods to set the state
    final map = fsrsCard.toMap();
    map['due'] = DateTime.fromMillisecondsSinceEpoch(card.due, isUtc: true).toIso8601String();
    map['stability'] = card.stability;
    map['difficulty'] = card.difficulty;
    // Note: FSRS 2.0 doesn't track reps/lapses - we track them ourselves in FlashCard

    // Map our state to FSRS state
    switch (card.state) {
      case CardState.newCard:
        // New cards don't have a state in FSRS terminology
        break;
      case CardState.learning:
        map['state'] = fsrs.State.learning.index;
        break;
      case CardState.review:
        map['state'] = fsrs.State.review.index;
        break;
      case CardState.relearning:
        map['state'] = fsrs.State.relearning.index;
        break;
    }

    if (card.lastReview != null) {
      map['lastReview'] = DateTime.fromMillisecondsSinceEpoch(
        card.lastReview!,
        isUtc: true,
      ).toIso8601String();
    }

    return fsrs.Card.fromMap(map);
  }
}
