import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import '../../../import/presentation/providers/import_provider.dart';
import '../../../study/presentation/screens/study_screen.dart';
import '../providers/deck_provider.dart';

class DeckListScreen extends ConsumerWidget {
  const DeckListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decksAsync = ref.watch(decksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ainki'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(deckRefreshProvider)(),
          ),
        ],
      ),
      body: decksAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(deckRefreshProvider)(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (decks) {
          if (decks.isEmpty) {
            return _buildEmptyState(context, ref);
          }
          return _buildDeckList(context, ref, decks);
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _importDeck(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Import'),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.library_books_outlined,
              size: 80,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            const SizedBox(height: 24),
            Text(
              'No Decks Yet',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Import an Anki deck (.apkg file) to get started',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => _importDeck(context, ref),
              icon: const Icon(Icons.file_upload),
              label: const Text('Import Deck'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeckList(
    BuildContext context,
    WidgetRef ref,
    List<DeckWithStats> decks,
  ) {
    // Filter to only show non-default decks with cards
    final visibleDecks = decks.where((d) => d.stats.totalCount > 0).toList();

    if (visibleDecks.isEmpty) {
      return _buildEmptyState(context, ref);
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: visibleDecks.length,
      itemBuilder: (context, index) {
        final deckWithStats = visibleDecks[index];
        return _DeckListItem(
          deckWithStats: deckWithStats,
          onTap: () => _startStudy(context, ref, deckWithStats),
        );
      },
    );
  }

  void _startStudy(BuildContext context, WidgetRef ref, DeckWithStats deck) {
    if (deck.stats.dueCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No cards due for review!')),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StudyScreen(deckId: deck.deck.id),
      ),
    );
  }

  Future<void> _importDeck(BuildContext context, WidgetRef ref) async {
    // Use FileType.any because .apkg is not a recognized MIME type on Android
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );

    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    if (file.path == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not access file')),
      );
      return;
    }

    // Manually check for .apkg extension
    if (!file.path!.toLowerCase().endsWith('.apkg')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an Anki deck file (.apkg)')),
      );
      return;
    }

    // Show import dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ImportDialog(filePath: file.path!),
    ).then((_) {
      // Refresh decks after import
      ref.read(deckRefreshProvider)();
    });
  }
}

class _DeckListItem extends StatelessWidget {
  final DeckWithStats deckWithStats;
  final VoidCallback onTap;

  const _DeckListItem({
    required this.deckWithStats,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final deck = deckWithStats.deck;
    final stats = deckWithStats.stats;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                deck.displayName,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              if (deck.isSubdeck)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    deck.parentName ?? '',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _StatBadge(
                    count: stats.newCount,
                    color: Colors.blue,
                    label: 'New',
                  ),
                  const SizedBox(width: 8),
                  _StatBadge(
                    count: stats.learningCount,
                    color: Colors.orange,
                    label: 'Learning',
                  ),
                  const SizedBox(width: 8),
                  _StatBadge(
                    count: stats.reviewCount,
                    color: Colors.green,
                    label: 'Review',
                  ),
                  const Spacer(),
                  Text(
                    '${stats.totalCount} cards',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final int count;
  final Color color;
  final String label;

  const _StatBadge({
    required this.count,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _ImportDialog extends ConsumerStatefulWidget {
  final String filePath;

  const _ImportDialog({required this.filePath});

  @override
  ConsumerState<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends ConsumerState<_ImportDialog> {
  @override
  void initState() {
    super.initState();
    // Start import automatically
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(importProvider.notifier).importApkg(widget.filePath);
    });
  }

  @override
  Widget build(BuildContext context) {
    final importState = ref.watch(importProvider);

    return AlertDialog(
      title: const Text('Importing Deck'),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (importState.isImporting) ...[
              LinearProgressIndicator(value: importState.progress),
              const SizedBox(height: 16),
              Text(importState.currentStage ?? 'Starting...'),
            ] else if (importState.error != null) ...[
              const Icon(Icons.error, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text(
                'Import failed: ${importState.error}',
                textAlign: TextAlign.center,
              ),
            ] else if (importState.result != null) ...[
              const Icon(Icons.check_circle, color: Colors.green, size: 48),
              const SizedBox(height: 16),
              Text('Successfully imported:'),
              const SizedBox(height: 8),
              Text('${importState.result!.notesImported} notes'),
              Text('${importState.result!.cardsImported} cards'),
              if (importState.result!.mediaFilesImported > 0)
                Text('${importState.result!.mediaFilesImported} media files'),
            ],
          ],
        ),
      ),
      actions: [
        if (!importState.isImporting)
          TextButton(
            onPressed: () {
              ref.read(importProvider.notifier).reset();
              Navigator.of(context).pop();
            },
            child: Text(importState.error != null ? 'Close' : 'Done'),
          ),
      ],
    );
  }
}
