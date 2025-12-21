import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/import_service.dart';

/// State for the import process
class ImportState {
  final bool isImporting;
  final String? currentStage;
  final double progress;
  final ImportResult? result;
  final String? error;

  const ImportState({
    this.isImporting = false,
    this.currentStage,
    this.progress = 0,
    this.result,
    this.error,
  });

  ImportState copyWith({
    bool? isImporting,
    String? currentStage,
    double? progress,
    ImportResult? result,
    String? error,
  }) {
    return ImportState(
      isImporting: isImporting ?? this.isImporting,
      currentStage: currentStage ?? this.currentStage,
      progress: progress ?? this.progress,
      result: result ?? this.result,
      error: error ?? this.error,
    );
  }
}

/// Notifier for import state
class ImportNotifier extends StateNotifier<ImportState> {
  final ImportService _importService;

  ImportNotifier(this._importService) : super(const ImportState());

  /// Import an APKG file
  Future<void> importApkg(String filePath) async {
    state = const ImportState(isImporting: true, progress: 0);

    try {
      final result = await _importService.importApkg(
        filePath,
        onProgress: (stage, progress) {
          state = state.copyWith(
            currentStage: stage,
            progress: progress,
          );
        },
      );

      if (result.success) {
        state = ImportState(
          isImporting: false,
          progress: 1.0,
          result: result,
        );
      } else {
        state = ImportState(
          isImporting: false,
          error: result.error,
        );
      }
    } catch (e) {
      state = ImportState(
        isImporting: false,
        error: e.toString(),
      );
    }
  }

  /// Reset the import state
  void reset() {
    state = const ImportState();
  }
}

/// Provider for ImportService
final importServiceProvider = Provider<ImportService>((ref) {
  return ImportService();
});

/// Provider for import state
final importProvider = StateNotifierProvider<ImportNotifier, ImportState>((ref) {
  final importService = ref.watch(importServiceProvider);
  return ImportNotifier(importService);
});
