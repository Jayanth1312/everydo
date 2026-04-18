import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:isar_community/isar.dart';
import '../models/theme_settings.dart';
import 'task_provider.dart';

part 'theme_provider.g.dart';

@Riverpod(keepAlive: true)
class ThemeIndex extends _$ThemeIndex {
  @override
  FutureOr<List<int>> build() async {
    try {
      final isar = await ref.read(isarServiceProvider).instance;
      final settings = await isar.themeSettings.where().findFirst();
      if (settings != null && settings.themeIndices.length == 7) {
        return settings.themeIndices;
      }
    } catch (e) {
      print('Failed to load theme settings: $e');
    }
    return List.filled(7, 0);
  }

  Future<void> setDayTheme(int day, int index) async {
    final currentList = state.asData?.value ?? List.filled(7, 0);
    if (currentList[day] == index) return;

    final newList = List<int>.from(currentList);
    newList[day] = index;

    await _saveToIsar(newList);
    state = AsyncData(newList);
  }

  Future<void> setAllThemes(int index) async {
    final newList = List.filled(7, index);

    // 1. Persist to DB first
    await _saveToIsar(newList);

    // 2. Clear state with new data so UI updates
    state = AsyncData(newList);
  }

  Future<void> _saveToIsar(List<int> newState) async {
    try {
      final isar = await ref.read(isarServiceProvider).instance;
      await isar.writeTxn(() async {
        final settings =
            await isar.themeSettings.where().findFirst() ?? ThemeSettings();
        settings.themeIndices = newState;
        await isar.themeSettings.put(settings);
      });
    } catch (e) {
      print('Failed to save theme settings: $e');
    }
  }
}

/// A synchronous helper to prevent UI flickering during load
@riverpod
List<int> currentThemeIndices(Ref ref) {
  return ref
      .watch(themeIndexProvider)
      .maybeWhen(data: (data) => data, orElse: () => List.filled(7, 0));
}

/// Tracks which day index the user is currently viewing (0 = Monday … 6 = Sunday).
/// The DiceButton reads this to display the correct face for the active day's theme.
@riverpod
class SelectedDay extends _$SelectedDay {
  @override
  int build() => 0;

  void setDay(int index) {
    if (state != index) state = index;
  }
}
