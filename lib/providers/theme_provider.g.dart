// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'theme_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Manages the active color palette index for each of the 7 days with robust Isar persistence.

@ProviderFor(ThemeIndex)
final themeIndexProvider = ThemeIndexProvider._();

/// Manages the active color palette index for each of the 7 days with robust Isar persistence.
final class ThemeIndexProvider
    extends $AsyncNotifierProvider<ThemeIndex, List<int>> {
  /// Manages the active color palette index for each of the 7 days with robust Isar persistence.
  ThemeIndexProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'themeIndexProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$themeIndexHash();

  @$internal
  @override
  ThemeIndex create() => ThemeIndex();
}

String _$themeIndexHash() => r'4fd227b49a523ca2b0f2260ea1d01ef92ec28630';

/// Manages the active color palette index for each of the 7 days with robust Isar persistence.

abstract class _$ThemeIndex extends $AsyncNotifier<List<int>> {
  FutureOr<List<int>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<int>>, List<int>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<int>>, List<int>>,
              AsyncValue<List<int>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// A synchronous helper to prevent UI flickering during load

@ProviderFor(currentThemeIndices)
final currentThemeIndicesProvider = CurrentThemeIndicesProvider._();

/// A synchronous helper to prevent UI flickering during load

final class CurrentThemeIndicesProvider
    extends $FunctionalProvider<List<int>, List<int>, List<int>>
    with $Provider<List<int>> {
  /// A synchronous helper to prevent UI flickering during load
  CurrentThemeIndicesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentThemeIndicesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentThemeIndicesHash();

  @$internal
  @override
  $ProviderElement<List<int>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<int> create(Ref ref) {
    return currentThemeIndices(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<int>>(value),
    );
  }
}

String _$currentThemeIndicesHash() =>
    r'06c40b908282bbf78dffefc8901f382a11703262';

/// Tracks which day index the user is currently viewing (0 = Monday … 6 = Sunday).
/// The DiceButton reads this to display the correct face for the active day's theme.

@ProviderFor(SelectedDay)
final selectedDayProvider = SelectedDayProvider._();

/// Tracks which day index the user is currently viewing (0 = Monday … 6 = Sunday).
/// The DiceButton reads this to display the correct face for the active day's theme.
final class SelectedDayProvider extends $NotifierProvider<SelectedDay, int> {
  /// Tracks which day index the user is currently viewing (0 = Monday … 6 = Sunday).
  /// The DiceButton reads this to display the correct face for the active day's theme.
  SelectedDayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedDayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedDayHash();

  @$internal
  @override
  SelectedDay create() => SelectedDay();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$selectedDayHash() => r'd574e2059a519d29f73e2ff2001c69e16e0cc011';

/// Tracks which day index the user is currently viewing (0 = Monday … 6 = Sunday).
/// The DiceButton reads this to display the correct face for the active day's theme.

abstract class _$SelectedDay extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
