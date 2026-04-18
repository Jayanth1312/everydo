import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:isar_community/isar.dart';
import '../models/task_model.dart';
import '../services/isar_service.dart';
import '../services/alarm_service.dart';

part 'task_provider.g.dart';

@Riverpod(keepAlive: true)
IsarService isarService(Ref ref) {
  final service = IsarService();
  ref.onDispose(() => service.close());
  return service;
}

@riverpod
class TaskEntries extends _$TaskEntries {
  @override
  FutureOr<Map<int, List<Task>>> build() async {
    return _loadTasks();
  }

  DateTime _getMonday(DateTime date) {
    int weekday = date.weekday;
    return date.subtract(Duration(days: weekday - 1)).copyWith(
      hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0
    );
  }

  Future<Map<int, List<Task>>> _loadTasks() async {
    final isar = await ref.watch(isarServiceProvider).instance;
    final now = DateTime.now();
    final monday = _getMonday(now);
    
    final tasks = await isar.tasks.where().findAll();
    
    final grouped = <int, List<Task>>{};
    for (var task in tasks) {
      final diff = task.date.difference(monday).inDays;
      if (diff >= 0 && diff < 7) {
        grouped.putIfAbsent(diff, () => []).add(task);
      }
    }
    
    for (var dayTasks in grouped.values) {
      dayTasks.sort((a, b) => a.order.compareTo(b.order));
    }

    return grouped;
  }

  Future<Task> addTask(int dayOffset, String title, {bool hasAlarm = false, bool isInterval = false, int? intervalMinutes, int? hour, int? minute}) async {
    final isar = await ref.read(isarServiceProvider).instance;
    final date = _getMonday(DateTime.now()).add(Duration(days: dayOffset));
    
    final currentData = state.value ?? {};
    final existingCount = currentData[dayOffset]?.length ?? 0;
    
    final task = Task()
      ..title = title
      ..date = date
      ..isCompleted = false
      ..hasAlarm = hasAlarm
      ..isInterval = isInterval
      ..intervalMinutes = intervalMinutes
      ..hour = hour
      ..minute = minute
      ..order = existingCount;

    await isar.writeTxn(() async {
      await isar.tasks.put(task);
    });

    ref.invalidateSelf();
    return task;
  }

  Future<void> toggleTask(Task task) async {
    final isar = await ref.read(isarServiceProvider).instance;
    task.isCompleted = !task.isCompleted;
    // Reset skip state when un-completing a task
    if (!task.isCompleted) {
      task.isSkipped = false;
    }

    await isar.writeTxn(() async {
      await isar.tasks.put(task);
    });

    // 1. Cancel alarm if task is being marked as completed/skipped
    if (task.isCompleted && task.hasAlarm) {
      await AlarmService().cancelAlarm(task.id);
    }
    
    // 2. RESCHEDULE alarm if task is being un-completed/un-skipped
    else if (!task.isCompleted && task.hasAlarm && task.hour != null && task.minute != null) {
      final now = DateTime.now();
      final monday = _getMonday(now);
      final dayIndex = task.date.difference(monday).inDays;
      
      if (dayIndex >= 0 && dayIndex < 7) {
        if (task.isInterval && task.intervalMinutes != null) {
          await AlarmService().scheduleIntervalReminder(
            id: task.id,
            title: task.title,
            dayIndex: dayIndex,
            startHour: task.hour!,
            startMinute: task.minute!,
            intervalMinutes: task.intervalMinutes!,
          );
        } else {
          await AlarmService().scheduleHabitAlarm(
            id: task.id,
            title: task.title,
            dayIndex: dayIndex,
            hour: task.hour!,
            minute: task.minute!,
          );
        }
      }
    }

    ref.invalidateSelf();
  }

  Future<void> deleteTask(Task task) async {
    final isar = await ref.read(isarServiceProvider).instance;

    // Cancel alarm if task has one
    if (task.hasAlarm) {
      await AlarmService().cancelAlarm(task.id);
    }

    await isar.writeTxn(() async {
      await isar.tasks.delete(task.id);
    });

    ref.invalidateSelf();
  }

  Future<void> updateTaskTitle(Task task, String newTitle) async {
    final isar = await ref.read(isarServiceProvider).instance;
    task.title = newTitle;

    await isar.writeTxn(() async {
      await isar.tasks.put(task);
    });

    ref.invalidateSelf();
  }

  Future<void> updateTask(Task task) async {
    final isar = await ref.read(isarServiceProvider).instance;
    await isar.writeTxn(() async {
      await isar.tasks.put(task);
    });
    ref.invalidateSelf();
  }
}
