import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/task_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../models/task_model.dart';
import '../widgets/dice_button.dart';
import '../widgets/expandable_fab.dart';
import '../widgets/add_habit_button.dart';
import '../services/alarm_service.dart';
import 'package:permission_handler/permission_handler.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _activeDayIndex = 0; // 0 for Monday, etc.
  bool _showPermissionBanner = false;
  final ScrollController _scrollController = ScrollController();
  DateTime _lastScrollDaySwitch = DateTime.now();

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    // Register callback so notification actions refresh the task list
    AlarmService.onTaskUpdated = () {
      ref.invalidate(taskEntriesProvider);
    };
  }

  @override
  void dispose() {
    AlarmService.onTaskUpdated = null;
    _scrollController.dispose();
    super.dispose();
  }

  void _switchToDay(int newIndex) {
    if (newIndex >= 0 && newIndex < 7 && newIndex != _activeDayIndex) {
      // Throttle switches slightly to avoid rapid jitter
      if (DateTime.now().difference(_lastScrollDaySwitch).inMilliseconds < 300) {
        return;
      }
      _lastScrollDaySwitch = DateTime.now();

      HapticFeedback.selectionClick();
      setState(() {
        _activeDayIndex = newIndex;
      });
      // Synchronize with global provider for widgets like DiceButton
      ref.read(selectedDayProvider.notifier).setDay(newIndex);
      // Snap to top of the new day
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _checkPermissions() async {
    // Check Notification Permission
    final status = await Permission.notification.status;
    if (!status.isGranted) {
      final result = await Permission.notification.request();
      if (!result.isGranted) {
        setState(() => _showPermissionBanner = true);
      }
    }

    // Check Exact Alarm Permission (Android 14+)
    if (await Permission.scheduleExactAlarm.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksData = ref.watch(taskEntriesProvider);
    final monday = _getMonday(DateTime.now());
    final themeIndex = ref.watch(
      currentThemeIndicesProvider.select((list) => list[0]),
    );
    final isStone = themeIndex == 4;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isStone ? Brightness.light : Brightness.dark,
        statusBarBrightness: isStone ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: tasksData.when(
          data: (tasksMap) => Stack(
            children: [
              NotificationListener<ScrollUpdateNotification>(
                onNotification: (notification) {
                  // Only listen to user scroll events, not programatic animateTo/jumpTo
                  if (notification.dragDetails != null) {
                    final pixels = notification.metrics.pixels;
                    final maxScroll = notification.metrics.maxScrollExtent;
                    final delta = notification.scrollDelta ?? 0;

                    if (pixels <= 0 && delta < -12) {
                      // Attempting to scroll UP at TOP -> Prev Day
                      _switchToDay(_activeDayIndex - 1);
                    } else if ((pixels >= maxScroll || maxScroll == 0) &&
                        delta > 12) {
                      // Attempting to scroll DOWN at BOTTOM -> Next Day
                      _switchToDay(_activeDayIndex + 1);
                    }
                  }
                  return false;
                },
                child: _buildWeekStack(tasksMap, monday),
              ),
              if (_showPermissionBanner) _buildPermissionBanner(),
              const ExpandableFab(),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }

  DateTime _getMonday(DateTime date) {
    int weekday = date.weekday;
    return date
        .subtract(Duration(days: weekday - 1))
        .copyWith(
          hour: 0,
          minute: 0,
          second: 0,
          millisecond: 0,
          microsecond: 0,
        );
  }

  Widget _buildWeekStack(Map<int, List<Task>> tasksMap, DateTime monday) {
    // Get total screen height for full edge-to-edge layout
    final double totalHeight = MediaQuery.of(context).size.height;
    final double topPadding = MediaQuery.of(context).padding.top;
    final double bottomInset = MediaQuery.of(context).padding.bottom;

    // Approximate base height for inactive day: padding(12*2) + font(48*height1.0) = 72
    const double inactiveHeight = 80.0;
    // Today shows the date below the day name when collapsed, so it needs more height
    const double todayInactiveHeight = 100.0;

    // Determine which day is today
    final todayIndex = List.generate(7, (i) => i).firstWhere(
      (i) =>
          DateFormat('yyyy-MM-dd').format(monday.add(Duration(days: i))) ==
          DateFormat('yyyy-MM-dd').format(DateTime.now()),
      orElse: () => -1,
    );

    // Calculate total inactive space to determine remaining space for the active day
    double totalInactiveHeight = 0;
    for (int i = 0; i < 7; i++) {
      if (i != _activeDayIndex) {
        double h = inactiveHeight;
        if (i == todayIndex) h = todayInactiveHeight;
        if (i == 0) h += topPadding;
        if (i == 6) h += bottomInset + 16;
        totalInactiveHeight += h;
      }
    }

    final double activeMinHeight = totalHeight - totalInactiveHeight;

    return SingleChildScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: totalHeight),
        child: Column(
          children: List.generate(7, (index) {
            final day = monday.add(Duration(days: index));
            final isActive = _activeDayIndex == index;
            final tasks = tasksMap[index] ?? [];

            // Get the correct height if inactive
            double currentInactiveHeight = (index == todayIndex)
                ? todayInactiveHeight
                : inactiveHeight;
            if (index == 0) currentInactiveHeight += topPadding;
            if (index == 6) currentInactiveHeight += bottomInset + 16;

            // Add top padding only for the very first item (if it's not the active one it might need some too)
            // or better yet, build it into _DaySection padding.

            final isToday =
                DateFormat('yyyy-MM-dd').format(day) ==
                DateFormat('yyyy-MM-dd').format(DateTime.now());

            final childWidget = GestureDetector(
              onTap: () {
                _switchToDay(index);
              },
              child: _DaySection(
                dayName: DateFormat('EEEE').format(day).toUpperCase(),
                dateString: DateFormat('MMMM, d yyyy — h:mma').format(day),
                tasks: tasks,
                isActive: isActive,
                isToday: isToday,
                dayIndex: index,
                appearanceLevel: index,
                // Pass extra padding if it's the first or last day
                topPadding: index == 0 ? topPadding : 0,
                bottomPadding: index == 6 ? bottomInset + 16 : 0,
              ),
            );

            if (isActive) {
              return ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: activeMinHeight.clamp(0, double.infinity),
                ),
                child: childWidget,
              );
            }
            return SizedBox(height: currentInactiveHeight, child: childWidget);
          }),
        ),
      ),
    );
  }

  Widget _buildPermissionBanner() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 20,
      right: 20,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.9),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.white),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Notifications are disabled. Alarms won\'t ring.',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Rajdhani',
                  ),
                ),
              ),
              TextButton(
                onPressed: () => openAppSettings(),
                child: const Text(
                  'ENABLE',
                  style: TextStyle(
                    color: Colors.white,
                    decoration: TextDecoration.underline,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white70, size: 20),
                onPressed: () => setState(() => _showPermissionBanner = false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaySection extends ConsumerWidget {
  final String dayName;
  final String dateString;
  final List<Task> tasks;
  final bool isActive;
  final bool isToday;
  final int dayIndex;
  final int appearanceLevel;
  final double topPadding;
  final double bottomPadding;

  const _DaySection({
    required this.dayName,
    required this.dateString,
    required this.tasks,
    required this.isActive,
    required this.isToday,
    required this.dayIndex,
    required this.appearanceLevel,
    this.topPadding = 0,
    this.bottomPadding = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Get the active palette from the theme provider
    final themeIndex = ref.watch(
      currentThemeIndicesProvider.select((list) => list[appearanceLevel % 7]),
    );
    final List<Color> surfaceShades = AppTheme.getSurfaceShades(themeIndex);

    final color = surfaceShades[appearanceLevel % surfaceShades.length];
    // Dynamic contrast coloring
    final bool isDark = color.computeLuminance() < 0.5;
    final Color textColor = AppTheme.getPrimaryTextColor(themeIndex, isDark);
    final Color secondaryColor = AppTheme.getSecondaryTextColor(
      themeIndex,
      isDark,
    );
    final Color placeholderColor = AppTheme.getPlaceholderColor(
      themeIndex,
      isDark,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutQuart,
      width: double.infinity,
      color: color,
      padding: EdgeInsets.only(
        left: 40,
        right: 40,
        top: (isActive ? 16 : 12) + topPadding,
        bottom: (isActive ? 16 : 12) + bottomPadding,
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              dayName,
                              style: Theme.of(context).textTheme.displayMedium
                                  ?.copyWith(
                                    fontSize: isActive ? 64 : 48,
                                    height: 1.0,
                                    color: textColor,
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (isActive || isToday) const SizedBox(height: 8),
              if (!isActive && isToday)
                Text(
                  dateString,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: secondaryColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              if (isActive) ...[
                Text(
                  dateString,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: secondaryColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 24),
                _buildTaskList(context, ref, textColor, secondaryColor),
                // Extra space to ensure tasks aren't hidden behind the bottom-aligned input
                const SizedBox(height: 80),
              ],
            ],
          ),
          if (isActive)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _NewTaskInput(
                dayIndex: dayIndex,
                textColor: textColor,
                placeholderColor: placeholderColor,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTaskList(
    BuildContext context,
    WidgetRef ref,
    Color textColor,
    Color mutedColor,
  ) {
    if (tasks.isEmpty) {
      return const SizedBox(height: 8);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: tasks
          .map(
            (task) => _TaskTile(
              task: task,
              textColor: textColor,
              appearanceLevel: appearanceLevel,
            ),
          )
          .toList(),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  final Task task;
  final Color textColor;
  final int appearanceLevel;

  const _TaskTile({
    required this.task,
    required this.textColor,
    required this.appearanceLevel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeIndex = ref.watch(
      currentThemeIndicesProvider.select((list) => list[appearanceLevel % 7]),
    );

    final List<Color> surfaceShades = AppTheme.getSurfaceShades(themeIndex);
    final color = surfaceShades[appearanceLevel % surfaceShades.length];
    final bool isDark = color.computeLuminance() < 0.5;

    final Color accentColor = AppTheme.getAccentColor(themeIndex, isDark);
    final Color doneTextColor = AppTheme.getDoneTextColor(themeIndex, isDark);

    // Compute contrast between checkbox fill and surface to ensure visibility
    final double accentLum = accentColor.computeLuminance();
    final double surfaceLum = color.computeLuminance();
    final double contrastRatio = (accentLum > surfaceLum)
        ? (accentLum + 0.05) / (surfaceLum + 0.05)
        : (surfaceLum + 0.05) / (accentLum + 0.05);

    // If accent blends into surface (low contrast), use white checkbox
    final Color checkboxFill = contrastRatio < 1.8 ? Colors.white : accentColor;
    final Color checkboxBorder = contrastRatio < 1.8
        ? Colors.white
        : accentColor;
    final Color checkIconColor = checkboxFill.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              ref.read(taskEntriesProvider.notifier).toggleTask(task);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: (task.isCompleted || task.isSkipped)
                      ? checkboxBorder
                      : textColor.withOpacity(0.4),
                  width: 2,
                ),
                color: (task.isCompleted || task.isSkipped)
                    ? checkboxFill
                    : Colors.transparent,
              ),
              child: task.isCompleted || task.isSkipped
                  ? Icon(
                      task.isSkipped
                          ? Icons.close_rounded
                          : Icons.check_rounded,
                      size: 16,
                      color: checkIconColor,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                ref.read(taskEntriesProvider.notifier).toggleTask(task);
              },
              onLongPress: () =>
                  _showTaskOptionsMenu(context, ref, task, themeIndex),
              child: Row(
                children: [
                  if (task.hasAlarm)
                    Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: Icon(
                        Icons.access_time_rounded,
                        size: 14,
                        color: task.isCompleted
                            ? doneTextColor.withOpacity(0.5)
                            : textColor.withOpacity(0.5),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      task.title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: (task.isCompleted || task.isSkipped)
                            ? doneTextColor
                            : textColor,
                        decoration: (task.isCompleted || task.isSkipped)
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: task.isSkipped
                            ? Colors.redAccent.withOpacity(0.8)
                            : task.isCompleted
                            ? doneTextColor.withOpacity(0.8)
                            : null,
                        decorationThickness:
                            (task.isCompleted || task.isSkipped) ? 2.0 : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showTaskOptionsMenu(
    BuildContext context,
    WidgetRef ref,
    Task task,
    int themeIndex,
  ) {
    HapticFeedback.mediumImpact();

    final palette = AppTheme.getSurfaceShades(themeIndex);
    final menuBg = palette[0];
    final bool isDark = menuBg.computeLuminance() < 0.5;
    final Color actualTextColor = AppTheme.getPrimaryTextColor(
      themeIndex,
      isDark,
    );
    final Color actualAccentColor = AppTheme.getAccentColor(themeIndex, isDark);
    final Color dividerColor = actualTextColor.withOpacity(0.1);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: menuBg,
          borderRadius: BorderRadius.circular(
            24,
          ), // More rounded for premium feel
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.edit_rounded, color: actualAccentColor),
              title: Text(
                'Edit',
                style: TextStyle(
                  color: actualTextColor,
                  fontFamily: 'Rajdhani',
                  fontWeight: FontWeight.w600,
                  fontSize: 20,
                ),
              ),
              onTap: () {
                Navigator.pop(ctx);
                if (task.hasAlarm) {
                  showAddHabitSheet(context, task: task);
                } else {
                  _showEditDialog(
                    context,
                    ref,
                    task,
                    actualAccentColor,
                    actualTextColor,
                    menuBg,
                  );
                }
              },
            ),
            Divider(height: 1, color: dividerColor, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(
                Icons.delete_rounded,
                color: Colors.redAccent,
              ),
              title: const Text(
                'Delete',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontFamily: 'Rajdhani',
                  fontWeight: FontWeight.w600,
                  fontSize: 20,
                ),
              ),
              onTap: () {
                Navigator.pop(ctx);
                HapticFeedback.heavyImpact();
                ref.read(taskEntriesProvider.notifier).deleteTask(task);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(
    BuildContext context,
    WidgetRef ref,
    Task task,
    Color accentColor,
    Color textColor,
    Color bgColor,
  ) {
    final controller = TextEditingController(text: task.title);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgColor,
        surfaceTintColor:
            Colors.transparent, // Disable surface tint for pure theme colors
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Edit Task',
          style: TextStyle(
            color: textColor,
            fontFamily: 'Rajdhani',
            fontWeight: FontWeight.w700,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          cursorColor: accentColor,
          style: TextStyle(
            color: textColor,
            fontFamily: 'Rajdhani',
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: 'Task name',
            hintStyle: TextStyle(color: textColor.withOpacity(0.3)),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accentColor.withOpacity(0.2)),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: accentColor, width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: textColor.withOpacity(0.6),
                fontFamily: 'Rajdhani',
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              final newTitle = controller.text.trim();
              if (newTitle.isNotEmpty && newTitle != task.title) {
                await ref
                    .read(taskEntriesProvider.notifier)
                    .updateTaskTitle(task, newTitle);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(
              'Save',
              style: TextStyle(
                color: accentColor,
                fontFamily: 'Rajdhani',
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewTaskInput extends ConsumerStatefulWidget {
  final int dayIndex;

  final Color textColor;
  final Color placeholderColor;

  const _NewTaskInput({
    required this.dayIndex,
    required this.textColor,
    required this.placeholderColor,
  });

  @override
  ConsumerState<_NewTaskInput> createState() => _NewTaskInputState();
}

class _NewTaskInputState extends ConsumerState<_NewTaskInput> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.trim().isNotEmpty) {
      ref
          .read(taskEntriesProvider.notifier)
          .addTask(widget.dayIndex, _controller.text.trim());
      _controller.clear();
      _focusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeIndex = ref.watch(
      currentThemeIndicesProvider.select((list) => list[widget.dayIndex]),
    );
    final List<Color> surfaceShades = AppTheme.getSurfaceShades(themeIndex);
    final color = surfaceShades[widget.dayIndex % surfaceShades.length];
    final bool isDark = color.computeLuminance() < 0.5;

    final Color accentColor = AppTheme.getAccentColor(themeIndex, isDark);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        onSubmitted: (_) => _submit(),
        cursorColor: accentColor,
        decoration: InputDecoration(
          hintText: "Add a new task...",
          hintStyle: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: widget.placeholderColor,
            fontWeight: FontWeight.w400,
          ),
          border: InputBorder.none,
        ),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: widget.textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
