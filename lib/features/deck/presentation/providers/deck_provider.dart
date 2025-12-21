import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../database/daos/daos.dart';
import '../../domain/entities/deck.dart';

/// Provider for the DeckDao
final deckDaoProvider = Provider<DeckDao>((ref) => DeckDao());

/// Provider for all decks with their stats
final decksProvider = FutureProvider<List<DeckWithStats>>((ref) async {
  final deckDao = ref.watch(deckDaoProvider);
  final decks = await deckDao.getAll();

  final result = <DeckWithStats>[];
  for (final deck in decks) {
    final stats = await deckDao.getStats(deck.id);
    result.add(DeckWithStats(deck: deck, stats: stats));
  }

  return result;
});

/// Provider to refresh decks
final deckRefreshProvider = Provider<void Function()>((ref) {
  return () => ref.invalidate(decksProvider);
});

/// Deck with its statistics
class DeckWithStats {
  final Deck deck;
  final DeckStats stats;

  const DeckWithStats({required this.deck, required this.stats});
}

/// Provider for a single deck
final deckProvider = FutureProvider.family<Deck?, int>((ref, deckId) async {
  final deckDao = ref.watch(deckDaoProvider);
  return await deckDao.getById(deckId);
});

/// Provider for deck statistics
final deckStatsProvider = FutureProvider.family<DeckStats, int>((ref, deckId) async {
  final deckDao = ref.watch(deckDaoProvider);
  return await deckDao.getStats(deckId);
});
