import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/task_model.dart';
import 'isar_service.dart';

/// Minimal background fallback — just cancel the notification to stop sound.
/// Database updates happen in the foreground callback instead (much more reliable).
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse details) async {
  WidgetsFlutterBinding.ensureInitialized();

  if (details.payload == null) return;
  final parts = details.payload!.split('|');
  if (parts.length < 2) return;
  final alarmId = int.tryParse(parts[1]);
  if (alarmId == null) return;

  // Just dismiss the notification to stop sound — that's all we can reliably do here
  final fln = FlutterLocalNotificationsPlugin();
  await fln.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notification'),
    ),
  );
  await fln.cancel(id: alarmId);
}

class AlarmService {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    try {
      tz.initializeTimeZones();
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      if (timeZoneName != null) {
        tz.setLocalLocation(tz.getLocation(timeZoneName));
      }
    } catch (e) {
      debugPrint('Timezone init error: $e');
    }

    try {
      const androidInit = AndroidInitializationSettings('@drawable/ic_notification');
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: DarwinInitializationSettings(),
      );

      await _notifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _handleNotificationAction,
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );

      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidPlugin != null) {
        const AndroidNotificationChannel channel = AndroidNotificationChannel(
          'everydo_alarms_v7',
          'Habit Reminders',
          description: 'Alarm notifications for habits and reminders.',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          showBadge: false,
          sound: RawResourceAndroidNotificationSound('alarm'),
        );
        await androidPlugin.createNotificationChannel(channel);
      }
    } catch (e) {
      debugPrint('Notification init error: $e');
    }
  }

  /// Static callback for UI refresh — set by HomeScreen
  static VoidCallback? onTaskUpdated;

  /// Foreground handler — this runs in the MAIN isolate where Isar is available.
  /// Because we use showsUserInterface: true, button taps come here.
  Future<void> _handleNotificationAction(NotificationResponse details) async {
    if (details.payload == null) return;

    final parts = details.payload!.split('|');
    if (parts.length < 2) return;

    final taskId = int.tryParse(parts[0]);
    final alarmId = int.tryParse(parts[1]);
    if (taskId == null || alarmId == null) return;

    // Always cancel the notification first (stops sound + removes from drawer)
    await _notifications.cancel(id: alarmId);

    // Handle actions that need database updates
    if (details.actionId == 'mark_done' || details.actionId == 'skip') {
      try {
        final isarService = IsarService();
        final isar = await isarService.instance;

        await isar.writeTxn(() async {
          final task = await isar.tasks.get(taskId);
          if (task != null) {
            task.isCompleted = true;
            if (details.actionId == 'skip') {
              task.isSkipped = true;
            }
            await isar.tasks.put(task);
          }
        });

        // Notify the UI to refresh
        onTaskUpdated?.call();
      } catch (_) {
        // Fail silently if Isar has issues
      }
    }
    // 'stop' just cancels the notification (already done above)
  }


  /// Stop a ringing alarm / cancel a scheduled alarm by taskId
  Future<void> cancelAlarm(int taskId) async {
    // Unique ID space for each task:
    // Habits: taskId * 100
    // Intervals: taskId * 100 + 1, + 2, ...
    await _notifications.cancel(id: taskId * 100);
    for (int i = 1; i <= 30; i++) {
      await _notifications.cancel(id: (taskId * 100) + i);
    }
  }

  /// Schedules a habit alarm with action buttons
  Future<void> scheduleHabitAlarm({
    required int id,
    required String title,
    required int dayIndex,
    required int hour,
    required int minute,
  }) async {
    DateTime scheduleDate = _getNextWeekdayOccurrence(dayIndex, hour, minute);

    await _notifications.zonedSchedule(
      id: id * 100, // Habit base ID
      title: 'Habit Reminder',
      body: 'Time for $title!',
      scheduledDate: tz.TZDateTime.from(scheduleDate, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'everydo_alarms_v7',
          'Habit Reminders',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          autoCancel: true,
          icon: '@drawable/ic_notification',
          sound: const RawResourceAndroidNotificationSound('alarm'),
          additionalFlags: Int32List.fromList(<int>[4]), // FLAG_INSISTENT
          audioAttributesUsage: AudioAttributesUsage.alarm,
          actions: <AndroidNotificationAction>[
            const AndroidNotificationAction(
              'mark_done',
              'Mark as Done',
              showsUserInterface: true, // Opens app → runs in foreground handler
            ),
            const AndroidNotificationAction(
              'skip',
              'Skip',
              showsUserInterface: true, // Opens app → runs in foreground handler
            ),
          ],
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      payload: '$id|${id * 100}',
    );
  }

  DateTime _getNextWeekdayOccurrence(int dayIndex, int hour, int minute) {
    DateTime now = DateTime.now();
    int targetWeekday = dayIndex + 1;

    DateTime result = DateTime(now.year, now.month, now.day, hour, minute);

    while (result.weekday != targetWeekday || result.isBefore(now)) {
      result = result.add(const Duration(days: 1));
    }

    return result;
  }

  /// Schedules repeating notifications at fixed intervals
  Future<void> scheduleIntervalReminder({
    required int id,
    required String title,
    required int dayIndex,
    required int startHour,
    required int startMinute,
    required int intervalMinutes,
  }) async {
    final now = DateTime.now();
    DateTime firstOccurrence = _getNextWeekdayOccurrence(
      dayIndex,
      startHour,
      startMinute,
    );

    for (int i = 1; i <= 20; i++) {
      final scheduledDate = firstOccurrence.add(
        Duration(minutes: intervalMinutes * (i - 1)),
      );

      if (scheduledDate.isBefore(now)) continue;

      await _notifications.zonedSchedule(
        id: (id * 100) + i,
        title: 'EveryDo Reminder',
        body: 'Time to $title!',
        scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'everydo_alarms_v7',
            'Habit Reminders',
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true,
            autoCancel: true,
            icon: '@drawable/ic_notification',
            sound: const RawResourceAndroidNotificationSound('alarm'),
            additionalFlags: Int32List.fromList(<int>[4]),
            audioAttributesUsage: AudioAttributesUsage.alarm,
            actions: <AndroidNotificationAction>[
              const AndroidNotificationAction(
                'mark_done',
                'Mark as Done',
                showsUserInterface: true,
              ),
              const AndroidNotificationAction(
                'skip',
                'Skip',
                showsUserInterface: true,
              ),
            ],
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: '$id|${(id * 100) + i}',
      );
    }
  }
}
