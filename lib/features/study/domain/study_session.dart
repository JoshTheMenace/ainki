import 'dart:collection';

import '../../../database/daos/daos.dart';
import '../../../features/deck/domain/entities/entities.dart';
import '../../../features/renderer/template_renderer.dart';
import '../../../scheduler/scheduler_service.dart';

/// Statistics for a study session
class SessionStats {
  final int newCards;
  final int learningCards;
  final int reviewCards;
  final int againCount;
  final int hardCount;
  final int goodCount;
  final int easyCount;
  final Duration totalTime;
  final DateTime startTime;

  const SessionStats({
    this.newCards = 0,
    this.learningCards = 0,
    this.reviewCards = 0,
    this.againCount = 0,
    this.hardCount = 0,
    this.goodCount = 0,
    this.easyCount = 0,
    this.totalTime = Duration.zero,
    required this.startTime,
  });

  int get totalReviewed => againCount + hardCount + goodCount + easyCount;
  int get totalCards => newCards + learningCards + reviewCards;

  double get accuracy {
    if (totalReviewed == 0) return 0;
    return (goodCount + easyCount) / totalReviewed;
  }

  SessionStats copyWith({
    int? newCards,
    int? learningCards,
    int? reviewCards,
    int? againCount,
    int? hardCount,
    int? goodCount,
    int? easyCount,
    Duration? totalTime,
    DateTime? startTime,
  }) {
    return SessionStats(
      newCards: newCards ?? this.newCards,
      learningCards: learningCards ?? this.learningCards,
      reviewCards: reviewCards ?? this.reviewCards,
      againCount: againCount ?? this.againCount,
      hardCount: hardCount ?? this.hardCount,
      goodCount: goodCount ?? this.goodCount,
      easyCount: easyCount ?? this.easyCount,
      totalTime: totalTime ?? this.totalTime,
      startTime: startTime ?? this.startTime,
    );
  }
}

/// A card ready to be studied with rendered content
class StudyCard {
  final FlashCard card;
  final Note note;
  final NoteType noteType;
  final RenderedCard rendered;
  final SchedulingPreview preview;
  final DateTime queuedAt;

  const StudyCard({
    required this.card,
    required this.note,
    required this.noteType,
    required this.rendered,
    required this.preview,
    required this.queuedAt,
  });
}

/// Manages a study session for a deck
class StudySession {
  final int deckId;
  final CardDao _cardDao;
  final NoteDao _noteDao;
  final NoteTypeDao _noteTypeDao;
  final ReviewLogDao _reviewLogDao;
  final SchedulerService _scheduler;
  final TemplateRenderer _renderer;

  /// Queue of cards to study
  final Queue<StudyCard> _queue = Queue();

  /// Cards being learned (will come back soon)
  final List<StudyCard> _learningQueue = [];

  /// Current session statistics
  SessionStats _stats;

  /// Maximum new cards per session
  final int maxNewCards;

  /// Maximum reviews per session
  final int maxReviews;

  /// Cached note types
  final Map<int, NoteType> _noteTypeCache = {};

  /// Cached notes
  final Map<int, Note> _noteCache = {};

  StudySession({
    required this.deckId,
    CardDao? cardDao,
    NoteDao? noteDao,
    NoteTypeDao? noteTypeDao,
    ReviewLogDao? reviewLogDao,
    SchedulerService? scheduler,
    TemplateRenderer? renderer,
    this.maxNewCards = 20,
    this.maxReviews = 200,
  })  : _cardDao = cardDao ?? CardDao(),
        _noteDao = noteDao ?? NoteDao(),
        _noteTypeDao = noteTypeDao ?? NoteTypeDao(),
        _reviewLogDao = reviewLogDao ?? ReviewLogDao(),
        _scheduler = scheduler ?? SchedulerService(),
        _renderer = renderer ?? TemplateRenderer(),
        _stats = SessionStats(startTime: DateTime.now());

  /// Get current statistics
  SessionStats get stats => _stats;

  /// Check if there are more cards to study
  bool get hasMoreCards => _queue.isNotEmpty || _learningQueue.isNotEmpty;

  /// Get the current card to study (null if none)
  StudyCard? get currentCard => _queue.isNotEmpty ? _queue.first : null;

  /// Get number of cards remaining
  int get remainingCount => _queue.length + _learningQueue.length;

  /// Initialize the session by loading due cards
  Future<void> initialize() async {
    _queue.clear();
    _learningQueue.clear();
    _noteTypeCache.clear();
    _noteCache.clear();

    // Load all note types for caching
    final noteTypes = await _noteTypeDao.getAll();
    for (final nt in noteTypes) {
      _noteTypeCache[nt.id] = nt;
    }

    // Get due cards
    final dueCards = await _cardDao.getDueCards(deckId);

    // Separate by type
    final newCards = <FlashCard>[];
    final learningCards = <FlashCard>[];
    final reviewCards = <FlashCard>[];

    for (final card in dueCards) {
      switch (card.state) {
        case CardState.newCard:
          newCards.add(card);
          break;
        case CardState.learning:
        case CardState.relearning:
          learningCards.add(card);
          break;
        case CardState.review:
          reviewCards.add(card);
          break;
      }
    }

    // Apply limits
    final limitedNew = newCards.take(maxNewCards).toList();
    final limitedReview = reviewCards.take(maxReviews).toList();

    // Update stats
    _stats = _stats.copyWith(
      newCards: limitedNew.length,
      learningCards: learningCards.length,
      reviewCards: limitedReview.length,
    );

    // Add to queue: learning first, then interleave new and review
    for (final card in learningCards) {
      await _addCardToQueue(card);
    }

    // Interleave new and review cards
    final combined = <FlashCard>[];
    var newIdx = 0;
    var reviewIdx = 0;

    while (newIdx < limitedNew.length || reviewIdx < limitedReview.length) {
      // Add a new card every few reviews
      if (newIdx < limitedNew.length &&
          (reviewIdx >= limitedReview.length || reviewIdx % 5 == 0)) {
        combined.add(limitedNew[newIdx++]);
      }
      if (reviewIdx < limitedReview.length) {
        combined.add(limitedReview[reviewIdx++]);
      }
    }

    for (final card in combined) {
      await _addCardToQueue(card);
    }
  }

  /// Add a card to the queue
  Future<void> _addCardToQueue(FlashCard card) async {
    // Get note
    var note = _noteCache[card.noteId];
    if (note == null) {
      note = await _noteDao.getById(card.noteId);
      if (note == null) return; // Skip invalid cards
      _noteCache[card.noteId] = note;
    }

    // Get note type
    final noteType = _noteTypeCache[note.noteTypeId];
    if (noteType == null) return; // Skip invalid cards

    // Render the card
    final rendered = _renderer.render(
      note: note,
      noteType: noteType,
      templateOrdinal: card.templateOrdinal,
    );

    // Get scheduling preview
    final preview = _scheduler.getSchedulingPreview(card);

    _queue.add(StudyCard(
      card: card,
      note: note,
      noteType: noteType,
      rendered: rendered,
      preview: preview,
      queuedAt: DateTime.now(),
    ));
  }

  /// Answer the current card with the given rating
  Future<void> answerCard(ReviewRating rating) async {
    if (_queue.isEmpty) return;

    final studyCard = _queue.removeFirst();
    final now = DateTime.now();

    // Calculate answer time
    final answerTime = now.difference(studyCard.queuedAt);

    // Process the review
    final result = _scheduler.reviewCard(studyCard.card, rating, now: now);

    // Save the updated card
    await _cardDao.update(result.card);

    // Save the review log with answer time
    final logWithTime = result.reviewLog.copyWith(
      answerTime: answerTime.inMilliseconds,
    );
    await _reviewLogDao.insert(logWithTime);

    // Update stats
    switch (rating) {
      case ReviewRating.again:
        _stats = _stats.copyWith(againCount: _stats.againCount + 1);
        break;
      case ReviewRating.hard:
        _stats = _stats.copyWith(hardCount: _stats.hardCount + 1);
        break;
      case ReviewRating.good:
        _stats = _stats.copyWith(goodCount: _stats.goodCount + 1);
        break;
      case ReviewRating.easy:
        _stats = _stats.copyWith(easyCount: _stats.easyCount + 1);
        break;
    }

    // If card is still in learning, re-add to queue when due
    if (result.card.state == CardState.learning ||
        result.card.state == CardState.relearning) {
      _scheduleForRelearning(result.card, result.nextInterval);
    }

    // Check if any learning cards are now due
    _checkLearningQueue();
  }

  /// Schedule a card to come back for relearning
  void _scheduleForRelearning(FlashCard card, Duration delay) {
    // For very short intervals, add back to queue soon
    // For longer intervals, they'll be picked up next session
    if (delay.inMinutes <= 30) {
      // Will be re-added when due
      Future.delayed(delay, () async {
        if (!hasMoreCards) return;
        await _addCardToQueue(card);
      });
    }
  }

  /// Check if any learning cards are now due
  void _checkLearningQueue() {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final dueCards = _learningQueue
        .where((sc) => sc.card.due <= now)
        .toList();

    for (final card in dueCards) {
      _learningQueue.remove(card);
      _queue.addFirst(card); // Learning cards get priority
    }
  }

  /// Skip the current card (bury it for the session)
  void skipCard() {
    if (_queue.isEmpty) return;
    _queue.removeFirst();
  }

  /// Get final session statistics
  SessionStats finishSession() {
    final endTime = DateTime.now();
    return _stats.copyWith(
      totalTime: endTime.difference(_stats.startTime),
    );
  }
}
