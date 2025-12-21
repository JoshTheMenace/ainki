import 'package:flutter_test/flutter_test.dart';
import 'package:ainki/scheduler/scheduler_service.dart';
import 'package:ainki/features/deck/domain/entities/card.dart';
import 'package:ainki/features/deck/domain/entities/review_log.dart';

void main() {
  group('SchedulerService', () {
    late SchedulerService scheduler;
    late DateTime now;

    setUp(() {
      // Use fixed time for reproducible tests
      now = DateTime.utc(2024, 1, 15, 12, 0, 0);

      // Create scheduler with fuzzing disabled for predictable results
      scheduler = SchedulerService(
        desiredRetention: 0.9,
        learningSteps: [
          const Duration(minutes: 1),
          const Duration(minutes: 10),
        ],
        relearningSteps: [
          const Duration(minutes: 10),
        ],
        enableFuzzing: false,
      );
    });

    FlashCard createNewCard({int id = 1}) {
      return FlashCard(
        id: id,
        noteId: 1,
        deckId: 1,
        templateOrdinal: 0,
        state: CardState.newCard,
        queue: CardQueue.newCard,
        due: now.millisecondsSinceEpoch,
        createdAt: now.millisecondsSinceEpoch,
        modifiedAt: now.millisecondsSinceEpoch,
      );
    }

    group('New Card Reviews', () {
      test('rating Again on new card puts it in learning state', () {
        final card = createNewCard();
        final result = scheduler.reviewCard(card, ReviewRating.again, now: now);

        expect(result.card.state, CardState.learning);
        expect(result.card.queue, CardQueue.learning);
        expect(result.card.reps, 1);
        expect(result.card.lapses, 0);
        expect(result.reviewLog.rating, ReviewRating.again);
      });

      test('rating Hard on new card puts it in learning state', () {
        final card = createNewCard();
        final result = scheduler.reviewCard(card, ReviewRating.hard, now: now);

        expect(result.card.state, CardState.learning);
        expect(result.card.reps, 1);
      });

      test('rating Good on new card puts it in learning state', () {
        final card = createNewCard();
        final result = scheduler.reviewCard(card, ReviewRating.good, now: now);

        expect(result.card.state, CardState.learning);
        expect(result.card.reps, 1);
      });

      test('rating Easy on new card may graduate immediately', () {
        final card = createNewCard();
        final result = scheduler.reviewCard(card, ReviewRating.easy, now: now);

        // Easy rating should give longer interval
        expect(result.card.reps, 1);
        expect(result.nextInterval.inMinutes, greaterThan(0));
      });

      test('review log contains correct card ID', () {
        final card = createNewCard(id: 42);
        final result = scheduler.reviewCard(card, ReviewRating.good, now: now);

        expect(result.reviewLog.cardId, 42);
        expect(result.reviewLog.reviewedAt, now.millisecondsSinceEpoch);
      });
    });

    group('Learning Card Progression', () {
      test('card progresses through learning steps', () {
        var card = createNewCard();

        // First review - Good
        var result = scheduler.reviewCard(card, ReviewRating.good, now: now);
        card = result.card;
        expect(card.state, CardState.learning);

        // Simulate time passing
        final laterTime = now.add(const Duration(minutes: 2));

        // Second review - Good (should graduate or continue)
        result = scheduler.reviewCard(card, ReviewRating.good, now: laterTime);
        card = result.card;

        expect(card.reps, 2);
      });

      test('Again rating resets learning progress', () {
        var card = createNewCard();

        // First Good
        var result = scheduler.reviewCard(card, ReviewRating.good, now: now);
        card = result.card;

        // Then Again - should reset
        final laterTime = now.add(const Duration(minutes: 2));
        result = scheduler.reviewCard(card, ReviewRating.again, now: laterTime);
        card = result.card;

        expect(card.state, CardState.learning);
        // Interval should be short
        expect(result.nextInterval.inMinutes, lessThanOrEqualTo(10));
      });
    });

    group('Review Card Scheduling', () {
      FlashCard createReviewCard() {
        return FlashCard(
          id: 1,
          noteId: 1,
          deckId: 1,
          templateOrdinal: 0,
          state: CardState.review,
          queue: CardQueue.review,
          due: now.millisecondsSinceEpoch,
          interval: 1,
          stability: 1.0,
          difficulty: 5.0,
          reps: 5,
          lapses: 0,
          lastReview: now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
          createdAt: now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
          modifiedAt: now.millisecondsSinceEpoch,
        );
      }

      test('Good rating on review card increases interval', () {
        final card = createReviewCard();
        final result = scheduler.reviewCard(card, ReviewRating.good, now: now);

        expect(result.card.state, CardState.review);
        expect(result.nextInterval.inDays, greaterThan(0));
      });

      test('Easy rating gives longer interval than Good', () {
        final card = createReviewCard();

        final goodResult = scheduler.reviewCard(card, ReviewRating.good, now: now);
        final easyResult = scheduler.reviewCard(card, ReviewRating.easy, now: now);

        expect(
          easyResult.nextInterval.inMinutes,
          greaterThanOrEqualTo(goodResult.nextInterval.inMinutes),
        );
      });

      test('Again rating on review card creates lapse', () {
        final card = createReviewCard();
        final result = scheduler.reviewCard(card, ReviewRating.again, now: now);

        // Card should be in relearning state
        expect(result.card.state, CardState.relearning);
        expect(result.card.lapses, card.lapses + 1);
      });
    });

    group('Scheduling Preview', () {
      test('preview shows different intervals for each rating', () {
        final card = createNewCard();
        final preview = scheduler.getSchedulingPreview(card, now: now);

        // All intervals should be non-negative
        expect(preview.againInterval.inSeconds, greaterThanOrEqualTo(0));
        expect(preview.hardInterval.inSeconds, greaterThanOrEqualTo(0));
        expect(preview.goodInterval.inSeconds, greaterThanOrEqualTo(0));
        expect(preview.easyInterval.inSeconds, greaterThanOrEqualTo(0));

        // Easy should generally be >= Good
        expect(
          preview.easyInterval.inSeconds,
          greaterThanOrEqualTo(preview.goodInterval.inSeconds),
        );
      });

      test('getInterval returns correct interval for rating', () {
        final card = createNewCard();
        final preview = scheduler.getSchedulingPreview(card, now: now);

        expect(preview.getInterval(ReviewRating.again), preview.againInterval);
        expect(preview.getInterval(ReviewRating.hard), preview.hardInterval);
        expect(preview.getInterval(ReviewRating.good), preview.goodInterval);
        expect(preview.getInterval(ReviewRating.easy), preview.easyInterval);
      });
    });

    group('Interval Formatting', () {
      test('formats minutes correctly', () {
        expect(SchedulingPreview.formatInterval(const Duration(minutes: 1)), '1m');
        expect(SchedulingPreview.formatInterval(const Duration(minutes: 10)), '10m');
        expect(SchedulingPreview.formatInterval(const Duration(minutes: 59)), '59m');
      });

      test('formats hours correctly', () {
        expect(SchedulingPreview.formatInterval(const Duration(hours: 1)), '1h');
        expect(SchedulingPreview.formatInterval(const Duration(hours: 23)), '23h');
      });

      test('formats days correctly', () {
        expect(SchedulingPreview.formatInterval(const Duration(days: 1)), '1d');
        expect(SchedulingPreview.formatInterval(const Duration(days: 7)), '7d');
        expect(SchedulingPreview.formatInterval(const Duration(days: 29)), '29d');
      });

      test('formats months correctly', () {
        expect(SchedulingPreview.formatInterval(const Duration(days: 30)), '1mo');
        expect(SchedulingPreview.formatInterval(const Duration(days: 60)), '2mo');
        expect(SchedulingPreview.formatInterval(const Duration(days: 90)), '3mo');
      });

      test('formats years correctly', () {
        expect(SchedulingPreview.formatInterval(const Duration(days: 365)), '1y');
        expect(SchedulingPreview.formatInterval(const Duration(days: 730)), '2y');
      });

      test('formats very short intervals', () {
        expect(SchedulingPreview.formatInterval(const Duration(seconds: 30)), '<1m');
        expect(SchedulingPreview.formatInterval(Duration.zero), '<1m');
      });
    });

    group('Retrievability', () {
      test('new card has zero retrievability', () {
        final card = createNewCard();
        final retrievability = scheduler.getRetrievability(card, now: now);

        expect(retrievability, 0.0);
      });

      test('recently reviewed card has high retrievability', () {
        final card = FlashCard(
          id: 1,
          noteId: 1,
          deckId: 1,
          templateOrdinal: 0,
          state: CardState.review,
          queue: CardQueue.review,
          due: now.add(const Duration(days: 1)).millisecondsSinceEpoch,
          interval: 1,
          stability: 1.0,
          difficulty: 5.0,
          reps: 5,
          lapses: 0,
          lastReview: now.millisecondsSinceEpoch,
          createdAt: now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
          modifiedAt: now.millisecondsSinceEpoch,
        );

        final retrievability = scheduler.getRetrievability(card, now: now);
        // Should be high since we just reviewed
        expect(retrievability, greaterThan(0.5));
      });
    });

    group('Due Check', () {
      test('overdue card is due', () {
        final card = FlashCard(
          id: 1,
          noteId: 1,
          deckId: 1,
          templateOrdinal: 0,
          state: CardState.review,
          queue: CardQueue.review,
          due: now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
          interval: 1,
          stability: 1.0,
          difficulty: 5.0,
          reps: 5,
          lapses: 0,
          lastReview: now.subtract(const Duration(days: 2)).millisecondsSinceEpoch,
          createdAt: now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
          modifiedAt: now.millisecondsSinceEpoch,
        );

        expect(scheduler.isDue(card, now: now), true);
      });

      test('future card is not due', () {
        final card = FlashCard(
          id: 1,
          noteId: 1,
          deckId: 1,
          templateOrdinal: 0,
          state: CardState.review,
          queue: CardQueue.review,
          due: now.add(const Duration(days: 1)).millisecondsSinceEpoch,
          interval: 1,
          stability: 1.0,
          difficulty: 5.0,
          reps: 5,
          lapses: 0,
          lastReview: now.millisecondsSinceEpoch,
          createdAt: now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
          modifiedAt: now.millisecondsSinceEpoch,
        );

        expect(scheduler.isDue(card, now: now), false);
      });
    });

    group('Review Log', () {
      test('review log captures interval changes', () {
        final card = FlashCard(
          id: 1,
          noteId: 1,
          deckId: 1,
          templateOrdinal: 0,
          state: CardState.review,
          queue: CardQueue.review,
          due: now.millisecondsSinceEpoch,
          interval: 5,
          stability: 2.0,
          difficulty: 5.0,
          reps: 5,
          lapses: 0,
          lastReview: now.subtract(const Duration(days: 5)).millisecondsSinceEpoch,
          createdAt: now.subtract(const Duration(days: 10)).millisecondsSinceEpoch,
          modifiedAt: now.millisecondsSinceEpoch,
        );

        final result = scheduler.reviewCard(card, ReviewRating.good, now: now);

        expect(result.reviewLog.lastInterval, 5);
        expect(result.reviewLog.newInterval, greaterThan(0));
        expect(result.reviewLog.lastStability, 2.0);
        expect(result.reviewLog.newStability, isNotNull);
      });
    });
  });

  group('ReviewRating', () {
    test('fromValue returns correct rating', () {
      expect(ReviewRating.fromValue(1), ReviewRating.again);
      expect(ReviewRating.fromValue(2), ReviewRating.hard);
      expect(ReviewRating.fromValue(3), ReviewRating.good);
      expect(ReviewRating.fromValue(4), ReviewRating.easy);
    });

    test('displayText returns readable text', () {
      expect(ReviewRating.again.displayText, 'Again');
      expect(ReviewRating.hard.displayText, 'Hard');
      expect(ReviewRating.good.displayText, 'Good');
      expect(ReviewRating.easy.displayText, 'Easy');
    });
  });

  group('CardState', () {
    test('fromValue returns correct state', () {
      expect(CardState.fromValue(0), CardState.newCard);
      expect(CardState.fromValue(1), CardState.learning);
      expect(CardState.fromValue(2), CardState.review);
      expect(CardState.fromValue(3), CardState.relearning);
    });

    test('unknown value returns newCard', () {
      expect(CardState.fromValue(99), CardState.newCard);
    });
  });
}
