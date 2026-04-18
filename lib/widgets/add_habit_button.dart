import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/task_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../models/task_model.dart';
import '../services/alarm_service.dart';

/// Top-level function to show the add-habit bottom sheet from anywhere
void showAddHabitSheet(BuildContext context, {Task? task}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddHabitSheet(task: task),
  );
}

class AddHabitButton extends ConsumerWidget {
  const AddHabitButton({super.key});

  void _showAddHabitSheet(BuildContext context, WidgetRef ref) {
    showAddHabitSheet(context);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeIndex = ref.watch(
      currentThemeIndicesProvider.select((list) => list[0]),
    );
    final palette = AppTheme.getSurfaceShades(themeIndex);

    return Positioned(
      right: 86,
      bottom: 28,
      child: GestureDetector(
        onTap: () => _showAddHabitSheet(context, ref),
        child: Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 5,
                spreadRadius: 1,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16.0, sigmaY: 16.0),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette[6],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddHabitSheet extends ConsumerStatefulWidget {
  final Task? task;
  const _AddHabitSheet({this.task});

  @override
  ConsumerState<_AddHabitSheet> createState() => _AddHabitSheetState();
}

class _AddHabitSheetState extends ConsumerState<_AddHabitSheet> {
  final TextEditingController _controller = TextEditingController();
  final List<bool> _selectedDays = List.generate(7, (_) => false);

  int _selectedHour = 8;
  int _selectedMinute = 25;
  String _selectedPeriod = 'AM';
  bool _is24Hour = false;

  bool _isIntervalMode = false;
  int _intervalMinutes = 60;

  final List<String> _dayLabels = ['M', 'T', 'W', 'TH', 'F', 'S', 'SU'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    
    if (widget.task != null) {
      _controller.text = widget.task!.title;
      _isIntervalMode = widget.task!.isInterval;
      _intervalMinutes = widget.task!.intervalMinutes ?? 60;
      
      // Determine day index from task.date
      // The database structure uses separate tasks for each day.
      // We can infer dayIndex from difference to Monday
      final monday = _getMonday(now);
      final dayIndex = widget.task!.date.difference(monday).inDays;
      if (dayIndex >= 0 && dayIndex < 7) {
        _selectedDays[dayIndex] = true;
      }
      
      _selectedHour = widget.task!.hour ?? now.hour;
      _selectedMinute = widget.task!.minute ?? now.minute;
    } else {
      _controller.text = '';
      _selectedMinute = now.minute;
      _selectedHour = now.hour;
    }
  }

  DateTime _getMonday(DateTime date) {
    int weekday = date.weekday;
    return date.subtract(Duration(days: weekday - 1)).copyWith(
      hour: 0, minute: 0, second: 0, millisecond: 0, microsecond: 0
    );
  }

  Future<void> _addHabits() async {
    final title = _controller.text.trim();
    if (title.isEmpty || !_selectedDays.contains(true)) return;

    int hour24 = _selectedHour;
    if (!_is24Hour) {
      if (_selectedPeriod == 'PM' && _selectedHour != 12) hour24 += 12;
      if (_selectedPeriod == 'AM' && _selectedHour == 12) hour24 = 0;
    }

    if (widget.task != null) {
      // Find the first selected day to update the existing task
      int firstSelectedDayIndex = _selectedDays.indexOf(true);
      if (firstSelectedDayIndex == -1) firstSelectedDayIndex = _selectedDays.indexOf(true); // Should not happen if UI validates

      // 1. Update Existing Task's base info and date
      final monday = _getMonday(DateTime.now());
      final task = widget.task!..title = title
        ..date = monday.add(Duration(days: firstSelectedDayIndex != -1 ? firstSelectedDayIndex : 0))
        ..hasAlarm = true
        ..isInterval = _isIntervalMode
        ..intervalMinutes = _isIntervalMode ? _intervalMinutes : null
        ..hour = hour24
        ..minute = _selectedMinute;
      
      // Update in Isar
      await ref.read(taskEntriesProvider.notifier).updateTask(task);

      // 2. Reschedule Alarm for this task
      await AlarmService().cancelAlarm(task.id);
      if (_isIntervalMode) {
        await AlarmService().scheduleIntervalReminder(
          id: task.id,
          title: title,
          dayIndex: firstSelectedDayIndex != -1 ? firstSelectedDayIndex : 0,
          startHour: hour24,
          startMinute: _selectedMinute,
          intervalMinutes: _intervalMinutes,
        );
      } else {
        await AlarmService().scheduleHabitAlarm(
          id: task.id,
          title: title,
          dayIndex: firstSelectedDayIndex != -1 ? firstSelectedDayIndex : 0,
          hour: hour24,
          minute: _selectedMinute,
        );
      }

      // 3. If multiple OTHER days were selected, create NEW instances for them (cloning)
      for (int i = 0; i < 7; i++) {
        if (_selectedDays[i] && i != firstSelectedDayIndex) {
          final newTask = await ref.read(taskEntriesProvider.notifier).addTask(
            i,
            title,
            hasAlarm: true,
            isInterval: _isIntervalMode,
            intervalMinutes: _isIntervalMode ? _intervalMinutes : null,
            hour: hour24,
            minute: _selectedMinute,
          );

          if (_isIntervalMode) {
            await AlarmService().scheduleIntervalReminder(
              id: newTask.id,
              title: title,
              dayIndex: i,
              startHour: hour24,
              startMinute: _selectedMinute,
              intervalMinutes: _intervalMinutes,
            );
          } else {
            await AlarmService().scheduleHabitAlarm(
              id: newTask.id,
              title: title,
              dayIndex: i,
              hour: hour24,
              minute: _selectedMinute,
            );
          }
        }
      }
    } else {
      // Original logic for new habits (up to 7 days)
      for (int i = 0; i < 7; i++) {
        if (_selectedDays[i]) {
          final task = await ref.read(taskEntriesProvider.notifier).addTask(
            i,
            title,
            hasAlarm: true,
            isInterval: _isIntervalMode,
            intervalMinutes: _isIntervalMode ? _intervalMinutes : null,
            hour: hour24,
            minute: _selectedMinute,
          );

          if (_isIntervalMode) {
            await AlarmService().scheduleIntervalReminder(
              id: task.id,
              title: title,
              dayIndex: i,
              startHour: hour24,
              startMinute: _selectedMinute,
              intervalMinutes: _intervalMinutes,
            );
          } else {
            await AlarmService().scheduleHabitAlarm(
              id: task.id,
              title: title,
              dayIndex: i,
              hour: hour24,
              minute: _selectedMinute,
            );
          }
        }
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildApplePicker({
    required int itemCount,
    required int selectedValue,
    required ValueChanged<int> onSelected,
    required Color textColor,
    bool isMinute = false,
    bool isPeriod = false,
    bool isIntervalLabel = false,
    int startValue = 0,
  }) {
    // For period (AM/PM) and interval labels, don't loop
    final bool shouldLoop = !isPeriod && !isIntervalLabel;
    // Large virtual count for infinite scroll illusion
    final int virtualCount = shouldLoop ? itemCount * 10000 : itemCount;
    // Start in the middle of virtual range so user can scroll both ways
    final int initialItem = shouldLoop
        ? (5000 * itemCount) + (selectedValue - startValue)
        : (isPeriod
              ? (selectedValue == 0 ? 0 : 1)
              : selectedValue - startValue);

    return SizedBox(
      height: 200,
      width: isPeriod ? 55 : (isIntervalLabel ? 75 : 55),
      child: ListWheelScrollView.useDelegate(
        itemExtent: 60,
        perspective: 0.005,
        diameterRatio: 1.2,
        physics: const FixedExtentScrollPhysics(),
        controller: FixedExtentScrollController(initialItem: initialItem),
        onSelectedItemChanged: (index) {
          HapticFeedback.selectionClick();
          if (shouldLoop) {
            onSelected((index % itemCount) + startValue);
          } else {
            onSelected(index + startValue);
          }
        },
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: virtualCount,
          builder: (context, index) {
            final int realIndex = shouldLoop ? index % itemCount : index;
            final val = realIndex + startValue;
            String label;
            if (isIntervalLabel) {
              final minutes = [30, 60, 120, 180, 240, 300, 360, 480];
              final m = minutes[realIndex % 8];
              label = m < 60 ? '${m}m' : '${(m / 60).floor()}h';
            } else {
              label = isPeriod
                  ? (val == 0 ? 'AM' : 'PM')
                  : (isMinute
                        ? val.toString().padLeft(2, '0')
                        : val.toString());
            }

            final isCurrent = isIntervalLabel
                ? [30, 60, 120, 180, 240, 300, 360, 480][realIndex % 8] ==
                      _intervalMinutes
                : isPeriod
                ? (val == 0 ? 'AM' : 'PM') == _selectedPeriod
                : (isMinute ? val == _selectedMinute : val == _selectedHour);

            return Center(
              child: Text(
                label,
                style: TextStyle(
                  color: isCurrent ? textColor : textColor.withOpacity(0.3),
                  fontSize: isCurrent ? 36 : 28,
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                  fontFamily: 'Rajdhani',
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Dynamic theme based on selected day OR first selected day
    int themeIndexForColors = 0;
    if (widget.task != null) {
      final monday = _getMonday(DateTime.now());
      themeIndexForColors = widget.task!.date.difference(monday).inDays.clamp(0, 6);
    } else {
      // Find first selected day
      themeIndexForColors = _selectedDays.indexOf(true);
      if (themeIndexForColors == -1) themeIndexForColors = 0;
    }

    final themeIndex = ref.watch(
      currentThemeIndicesProvider.select((list) => list[themeIndexForColors]),
    );
    final palette = AppTheme.getSurfaceShades(themeIndex);
    final Color finalBgColor = (themeIndex == 4) ? palette[4] : palette[0];
    final bool isDark = finalBgColor.computeLuminance() < 0.5;
    final textColor = AppTheme.getPrimaryTextColor(themeIndex, isDark);
    final accentColor = AppTheme.getAccentColor(themeIndex, isDark);

    // Calculate contrast text for elements using the accent color as background
    final Color textOnAccent = accentColor.computeLuminance() > 0.6 
        ? (isDark ? Colors.black : Colors.white) 
        : Colors.white;

    // Auto-detect 24h format from device once on layout
    _is24Hour = MediaQuery.of(context).alwaysUse24HourFormat;

    // Adjust current hour rotation if switching to/from 12h representation for the first time
    if (!_is24Hour) {
      if (_selectedHour > 12) {
        _selectedHour -= 12;
        _selectedPeriod = 'PM';
      } else if (_selectedHour == 0) {
        _selectedHour = 12;
        _selectedPeriod = 'AM';
      } else if (_selectedHour == 12) {
        _selectedPeriod = 'PM';
      } else {
        _selectedPeriod = 'AM';
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: finalBgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        color: (themeIndex == 4) ? Colors.white : accentColor,
                        fontSize: 20,
                        fontFamily: 'Rajdhani',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    widget.task != null
                        ? (_isIntervalMode ? 'Edit Reminder' : 'Edit Habit')
                        : (_isIntervalMode ? 'Add Reminder' : 'Add Habit'),
                    style: TextStyle(
                      color: textColor,
                      fontSize: 24,
                      fontFamily: 'Rajdhani',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: _addHabits,
                    child: Text(
                      'Save',
                      style: TextStyle(
                        color: (themeIndex == 4) ? Colors.white : accentColor,
                        fontSize: 20,
                        fontFamily: 'Rajdhani',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Mode Selector (Alarm vs Interval)
              Container(
                margin: const EdgeInsets.symmetric(vertical: 10),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.black.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isIntervalMode = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: !_isIntervalMode
                                ? accentColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'One-time',
                            style: TextStyle(
                              color: !_isIntervalMode
                                  ? textOnAccent
                                  : textColor,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Rajdhani',
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isIntervalMode = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: _isIntervalMode
                                ? accentColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Repeated',
                            style: TextStyle(
                              color: _isIntervalMode ? textOnAccent : textColor,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Rajdhani',
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // Side-by-Side Picker Row
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Clock Section (Starts At)
                  Expanded(
                    flex: _isIntervalMode ? 3 : 1,
                    child: Column(
                      children: [
                        Text(
                          'Starts At',
                          style: TextStyle(
                            color: textColor.withOpacity(0.5),
                            fontSize: 16,
                            fontFamily: 'Rajdhani',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              height: 60,
                              decoration: BoxDecoration(
                                border: Border.symmetric(
                                  horizontal: BorderSide(
                                    color: textColor.withOpacity(0.12),
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _buildApplePicker(
                                  itemCount: _is24Hour ? 24 : 12,
                                  selectedValue: _selectedHour,
                                  onSelected: (val) =>
                                      setState(() => _selectedHour = val),
                                  textColor: textColor,
                                  startValue: _is24Hour ? 0 : 1,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  ':',
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 24,
                                    fontFamily: 'Rajdhani',
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                _buildApplePicker(
                                  itemCount: 60,
                                  selectedValue: _selectedMinute,
                                  onSelected: (val) =>
                                      setState(() => _selectedMinute = val),
                                  textColor: textColor,
                                  isMinute: true,
                                ),
                                if (!_is24Hour) ...[
                                  const SizedBox(width: 4),
                                  _buildApplePicker(
                                    itemCount: 2,
                                    selectedValue: _selectedPeriod == 'AM'
                                        ? 0
                                        : 1,
                                    onSelected: (val) => setState(
                                      () => _selectedPeriod = val == 0
                                          ? 'AM'
                                          : 'PM',
                                    ),
                                    textColor: textColor,
                                    isPeriod: true,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Interval Section (Repeat Every)
                  if (_isIntervalMode) ...[
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: Column(
                        children: [
                          Text(
                            'Repeat Every',
                            style: TextStyle(
                              color: textColor.withOpacity(0.5),
                              fontSize: 16,
                              fontFamily: 'Rajdhani',
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                height: 60,
                                decoration: BoxDecoration(
                                  border: Border.symmetric(
                                    horizontal: BorderSide(
                                      color: textColor.withOpacity(0.12),
                                      width: 1,
                                    ),
                                  ),
                                ),
                              ),
                              _buildApplePicker(
                                itemCount: 8,
                                selectedValue: _intervalMinutes,
                                onSelected: (val) {
                                  final minutes = [
                                    30,
                                    60,
                                    120,
                                    180,
                                    240,
                                    300,
                                    360,
                                    480,
                                  ];
                                  setState(
                                    () => _intervalMinutes = minutes[val],
                                  );
                                },
                                textColor: textColor,
                                isIntervalLabel: true,
                                startValue: 0,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              // Form Content
              Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.black.withOpacity(0.03),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    // Repeat (Days)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Schedule',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontFamily: 'Rajdhani',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(
                              7,
                              (index) => GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(
                                    () => _selectedDays[index] =
                                        !_selectedDays[index],
                                  );
                                },
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _selectedDays[index]
                                        ? accentColor
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: _selectedDays[index]
                                          ? accentColor
                                          : textColor.withOpacity(0.2),
                                    ),
                                  ),
                                  child: Text(
                                    _dayLabels[index],
                                    style: TextStyle(
                                      color: _selectedDays[index]
                                          ? textOnAccent
                                          : textColor,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: textColor.withOpacity(0.1)),
                    // Label (Redesigned as prominent placeholder input)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      child: TextField(
                        controller: _controller,
                        cursorColor: accentColor,
                        style: TextStyle(
                          color: textColor,
                          fontFamily: 'Rajdhani',
                          fontSize: 20, // Further reduced from 24
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                        decoration: InputDecoration(
                          hintText: _isIntervalMode
                              ? 'Reminder name'
                              : 'Habit name',
                          hintStyle: TextStyle(
                            color: textColor.withOpacity(0.15),
                            fontFamily: 'Rajdhani',
                            fontWeight: FontWeight.w700,
                            fontSize: 20, // Consistent with input
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          isCollapsed: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
