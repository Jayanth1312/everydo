import 'package:isar_community/isar.dart';
import '../models/task_model.dart';
import '../models/theme_settings.dart';

import 'package:path_provider/path_provider.dart';

class IsarService {
  Isar? _isar;

  Future<Isar> get instance async {
    if (_isar != null) return _isar!;
    _isar = await _openDB();
    return _isar!;
  }

  Future<Isar> _openDB() async {
    final dir = await getApplicationDocumentsDirectory();
    final name = Isar.defaultName;
    
    // Check if Isar is already open to avoid 'Database already open' error
    final existing = Isar.getInstance(name);
    if (existing != null && existing.isOpen) return existing;

    int retries = 3;
    while (true) {
      try {
        return await Isar.open(
          [TaskSchema, ThemeSettingsSchema],
          directory: dir.path,
          name: name,
          inspector: false, // ALWAYS disable inspector in release to prevent hangs
        );
      } catch (e) {
        if (--retries <= 0) {
          // One last attempt to get the instance if opening failed
          final lastTry = Isar.getInstance(name);
          if (lastTry != null) return lastTry;
          rethrow;
        }
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
  }

  Future<void> close() async {
    await _isar?.close();
    _isar = null;
  }
}
