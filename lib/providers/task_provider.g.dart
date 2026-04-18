// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(isarService)
final isarServiceProvider = IsarServiceProvider._();

final class IsarServiceProvider
    extends $FunctionalProvider<IsarService, IsarService, IsarService>
    with $Provider<IsarService> {
  IsarServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isarServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isarServiceHash();

  @$internal
  @override
  $ProviderElement<IsarService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  IsarService create(Ref ref) {
    return isarService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IsarService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IsarService>(value),
    );
  }
}

String _$isarServiceHash() => r'c3341542798e7d9104957e53d7b94f1d6d33e264';

@ProviderFor(TaskEntries)
final taskEntriesProvider = TaskEntriesProvider._();

final class TaskEntriesProvider
    extends $AsyncNotifierProvider<TaskEntries, Map<int, List<Task>>> {
  TaskEntriesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'taskEntriesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taskEntriesHash();

  @$internal
  @override
  TaskEntries create() => TaskEntries();
}

String _$taskEntriesHash() => r'1fe122495f002b9abb20ce5cd49783df47563eab';

abstract class _$TaskEntries extends $AsyncNotifier<Map<int, List<Task>>> {
  FutureOr<Map<int, List<Task>>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<Map<int, List<Task>>>, Map<int, List<Task>>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<Map<int, List<Task>>>,
                Map<int, List<Task>>
              >,
              AsyncValue<Map<int, List<Task>>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
