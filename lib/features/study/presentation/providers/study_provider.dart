import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../deck/domain/entities/review_log.dart';
import '../../domain/study_session.dart';

/// State for the study screen
class StudyState {
  final StudySession? session;
  final StudyCard? currentCard;
  final bool isShowingAnswer;
  final bool isLoading;
  final bool isComplete;
  final SessionStats? finalStats;
  final String? error;

  const StudyState({
    this.session,
    this.currentCard,
    this.isShowingAnswer = false,
    this.isLoading = false,
    this.isComplete = false,
    this.finalStats,
    this.error,
  });

  StudyState copyWith({
    StudySession? session,
    StudyCard? currentCard,
    bool? isShowingAnswer,
    bool? isLoading,
    bool? isComplete,
    SessionStats? finalStats,
    String? error,
  }) {
    return StudyState(
      session: session ?? this.session,
      currentCard: currentCard ?? this.currentCard,
      isShowingAnswer: isShowingAnswer ?? this.isShowingAnswer,
      isLoading: isLoading ?? this.isLoading,
      isComplete: isComplete ?? this.isComplete,
      finalStats: finalStats ?? this.finalStats,
      error: error ?? this.error,
    );
  }
}

/// Notifier for study session state
class StudyNotifier extends StateNotifier<StudyState> {
  StudyNotifier() : super(const StudyState());

  /// Start a new study session for a deck
  Future<void> startSession(int deckId) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final session = StudySession(deckId: deckId);
      await session.initialize();

      if (!session.hasMoreCards) {
        state = StudyState(
          session: session,
          isComplete: true,
          finalStats: session.stats,
        );
        return;
      }

      state = StudyState(
        session: session,
        currentCard: session.currentCard,
        isShowingAnswer: false,
      );
    } catch (e) {
      state = StudyState(error: e.toString());
    }
  }

  /// Show the answer for the current card
  void showAnswer() {
    state = state.copyWith(isShowingAnswer: true);
  }

  /// Answer the current card with a rating
  Future<void> answerCard(ReviewRating rating) async {
    final session = state.session;
    if (session == null) return;

    await session.answerCard(rating);

    if (!session.hasMoreCards) {
      state = StudyState(
        session: session,
        isComplete: true,
        finalStats: session.finishSession(),
      );
      return;
    }

    state = StudyState(
      session: session,
      currentCard: session.currentCard,
      isShowingAnswer: false,
    );
  }

  /// Skip the current card
  void skipCard() {
    final session = state.session;
    if (session == null) return;

    session.skipCard();

    if (!session.hasMoreCards) {
      state = StudyState(
        session: session,
        isComplete: true,
        finalStats: session.finishSession(),
      );
      return;
    }

    state = StudyState(
      session: session,
      currentCard: session.currentCard,
      isShowingAnswer: false,
    );
  }

  /// End the session early
  void endSession() {
    final session = state.session;
    if (session == null) return;

    state = StudyState(
      session: session,
      isComplete: true,
      finalStats: session.finishSession(),
    );
  }
}

/// Provider for study state
final studyProvider = StateNotifierProvider<StudyNotifier, StudyState>((ref) {
  return StudyNotifier();
});
