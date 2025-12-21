import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_html/flutter_html.dart';

import '../../../../scheduler/scheduler_service.dart';
import '../../../deck/domain/entities/review_log.dart';
import '../../../deck/presentation/providers/deck_provider.dart';
import '../../domain/study_session.dart';
import '../providers/study_provider.dart';
import '../../../renderer/template_renderer.dart';

class StudyScreen extends ConsumerStatefulWidget {
  final int deckId;

  const StudyScreen({super.key, required this.deckId});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(studyProvider.notifier).startSession(widget.deckId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final studyState = ref.watch(studyProvider);
    final deckAsync = ref.watch(deckProvider(widget.deckId));

    final deckName = deckAsync.when(
      data: (deck) => deck?.displayName ?? 'Study',
      loading: () => 'Study',
      error: (_, __) => 'Study',
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(deckName),
        actions: [
          if (studyState.session != null && !studyState.isComplete)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _confirmEndSession(context),
            ),
        ],
      ),
      body: _buildBody(context, studyState),
    );
  }

  Widget _buildBody(BuildContext context, StudyState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: ${state.error}'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Go Back'),
            ),
          ],
        ),
      );
    }

    if (state.isComplete) {
      return _buildCompletionScreen(context, state.finalStats);
    }

    final currentCard = state.currentCard;
    if (currentCard == null) {
      return const Center(child: Text('No cards available'));
    }

    return _CardStudyView(
      studyCard: currentCard,
      isShowingAnswer: state.isShowingAnswer,
      remainingCount: state.session?.remainingCount ?? 0,
      stats: state.session?.stats,
      onShowAnswer: () => ref.read(studyProvider.notifier).showAnswer(),
      onAnswer: (rating) => ref.read(studyProvider.notifier).answerCard(rating),
    );
  }

  Widget _buildCompletionScreen(BuildContext context, SessionStats? stats) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.celebration,
              size: 80,
              color: Colors.amber,
            ),
            const SizedBox(height: 24),
            Text(
              'Congratulations!',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'You\'ve finished studying for now',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.grey,
                  ),
            ),
            if (stats != null) ...[
              const SizedBox(height: 32),
              _StatsCard(stats: stats),
            ],
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(deckRefreshProvider)();
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.home),
              label: const Text('Back to Decks'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmEndSession(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Session?'),
        content: const Text(
          'Your progress has been saved. Are you sure you want to stop studying?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Continue'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(studyProvider.notifier).endSession();
            },
            child: const Text('End Session'),
          ),
        ],
      ),
    );
  }
}

class _CardStudyView extends StatelessWidget {
  final StudyCard studyCard;
  final bool isShowingAnswer;
  final int remainingCount;
  final SessionStats? stats;
  final VoidCallback onShowAnswer;
  final void Function(ReviewRating) onAnswer;

  const _CardStudyView({
    required this.studyCard,
    required this.isShowingAnswer,
    required this.remainingCount,
    required this.stats,
    required this.onShowAnswer,
    required this.onAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Progress bar
        _ProgressBar(
          remainingCount: remainingCount,
          stats: stats,
        ),

        // Card content
        Expanded(
          child: GestureDetector(
            onTap: isShowingAnswer ? null : onShowAnswer,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _CardContent(
                studyCard: studyCard,
                isShowingAnswer: isShowingAnswer,
              ),
            ),
          ),
        ),

        // Bottom buttons
        if (isShowingAnswer)
          _RatingButtons(
            preview: studyCard.preview,
            onAnswer: onAnswer,
          )
        else
          _ShowAnswerButton(onTap: onShowAnswer),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final int remainingCount;
  final SessionStats? stats;

  const _ProgressBar({
    required this.remainingCount,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final reviewed = stats?.totalReviewed ?? 0;
    final total = remainingCount + reviewed;
    final progress = total > 0 ? reviewed / total : 0.0;

    return Column(
      children: [
        LinearProgressIndicator(
          value: progress,
          minHeight: 4,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$remainingCount remaining',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                '$reviewed reviewed',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CardContent extends StatelessWidget {
  final StudyCard studyCard;
  final bool isShowingAnswer;

  const _CardContent({
    required this.studyCard,
    required this.isShowingAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final css = studyCard.rendered.css;
    final html = isShowingAnswer
        ? studyCard.rendered.answerHtml
        : studyCard.rendered.questionHtml;

    // Wrap content in styled container
    final styledHtml = '''
      <style>
        $css
        .cloze-blank {
          color: #2196F3;
          font-weight: bold;
        }
        .cloze-answer {
          color: #4CAF50;
          font-weight: bold;
        }
      </style>
      <div class="card">
        $html
      </div>
    ''';

    return Card(
      elevation: 2,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        child: Html(
          data: styledHtml,
          style: {
            'body': Style(
              fontSize: FontSize(18),
              textAlign: TextAlign.center,
            ),
            '.card': Style(
              padding: HtmlPaddings.all(16),
            ),
          },
        ),
      ),
    );
  }
}

class _ShowAnswerButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ShowAnswerButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text(
          'Show Answer',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}

class _RatingButtons extends StatelessWidget {
  final SchedulingPreview preview;
  final void Function(ReviewRating) onAnswer;

  const _RatingButtons({
    required this.preview,
    required this.onAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _RatingButton(
              rating: ReviewRating.again,
              interval: preview.againInterval,
              color: Colors.red,
              onTap: () => onAnswer(ReviewRating.again),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _RatingButton(
              rating: ReviewRating.hard,
              interval: preview.hardInterval,
              color: Colors.orange,
              onTap: () => onAnswer(ReviewRating.hard),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _RatingButton(
              rating: ReviewRating.good,
              interval: preview.goodInterval,
              color: Colors.green,
              onTap: () => onAnswer(ReviewRating.good),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _RatingButton(
              rating: ReviewRating.easy,
              interval: preview.easyInterval,
              color: Colors.blue,
              onTap: () => onAnswer(ReviewRating.easy),
            ),
          ),
        ],
      ),
    );
  }
}

class _RatingButton extends StatelessWidget {
  final ReviewRating rating;
  final Duration interval;
  final Color color;
  final VoidCallback onTap;

  const _RatingButton({
    required this.rating,
    required this.interval,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            rating.displayText,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(
            SchedulingPreview.formatInterval(interval),
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final SessionStats stats;

  const _StatsCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              'Session Summary',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(
                  label: 'Reviewed',
                  value: '${stats.totalReviewed}',
                ),
                _StatItem(
                  label: 'Accuracy',
                  value: '${(stats.accuracy * 100).round()}%',
                ),
                _StatItem(
                  label: 'Time',
                  value: _formatDuration(stats.totalTime),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _RatingStatItem(
                  label: 'Again',
                  count: stats.againCount,
                  color: Colors.red,
                ),
                _RatingStatItem(
                  label: 'Hard',
                  count: stats.hardCount,
                  color: Colors.orange,
                ),
                _RatingStatItem(
                  label: 'Good',
                  count: stats.goodCount,
                  color: Colors.green,
                ),
                _RatingStatItem(
                  label: 'Easy',
                  count: stats.easyCount,
                  color: Colors.blue,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    if (duration.inMinutes < 1) {
      return '${duration.inSeconds}s';
    } else if (duration.inHours < 1) {
      return '${duration.inMinutes}m';
    } else {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    }
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _RatingStatItem extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _RatingStatItem({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              '$count',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
