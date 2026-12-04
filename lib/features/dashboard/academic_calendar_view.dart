
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/due_format.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/deadline_picker.dart';
import '../../domain/models/group.dart';
import '../../domain/models/personal_task.dart';
import '../../providers.dart';
import '../groups/group_detail_screen.dart';
import '../tasks/task_tile.dart';
import 'task_editor_sheet.dart';

enum _CalendarSpan { month, week }

class AcademicCalendarView extends ConsumerStatefulWidget {
  const AcademicCalendarView({
    super.key,
    required this.tasks,
    required this.now,
  });

  final List<PersonalTask> tasks;
  final DateTime now;

  @override
  ConsumerState<AcademicCalendarView> createState() =>
      _AcademicCalendarViewState();
}

class _AcademicCalendarViewState
    extends ConsumerState<AcademicCalendarView> {
  late DateTime _selectedDate;
  late DateTime _focusedMonth;

  _CalendarSpan _span = _CalendarSpan.month;

  @override
  void initState() {
    super.initState();

    final now = widget.now;

    _selectedDate = _dayKey(now);
    _focusedMonth = DateTime(now.year, now.month, 1);
  }

  static DateTime _dayKey(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  void _selectDate(DateTime day) {
    setState(() {
      _selectedDate = _dayKey(day);
      _focusedMonth = DateTime(day.year, day.month, 1);
    });
  }

  void _shiftPeriod(int delta) {
    setState(() {
      if (_span == _CalendarSpan.month) {
        _focusedMonth = DateTime(
          _focusedMonth.year,
          _focusedMonth.month + delta,
          1,
        );
      } else {
        final next = _selectedDate.add(
          Duration(days: 7 * delta),
        );

        _selectedDate = _dayKey(next);
        _focusedMonth = DateTime(next.year, next.month, 1);
      }
    });
  }

  void _jumpToday() {
    _selectDate(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.now;
    final today = _dayKey(now);

    final groupItems =
        ref.watch(allGroupTasksProvider).valueOrNull ?? const [];

    final personalByDay = <DateTime, List<PersonalTask>>{};

    for (final task in widget.tasks) {
      final due = task.dueAt;

      if (due == null) continue;

      personalByDay.putIfAbsent(
        _dayKey(due),
        () => [],
      ).add(task);
    }

    final groupByDay =
        <DateTime, List<(TaskGroup, GroupTask)>>{};

    for (final item in groupItems) {
      final due = item.$2.dueAt;

      if (due == null) continue;

      groupByDay.putIfAbsent(
        _dayKey(due),
        () => [],
      ).add(item);
    }

    final selectedPersonal =
        personalByDay[_selectedDate] ?? const [];

    final selectedGroup =
        groupByDay[_selectedDate] ?? const [];

    final calendarCard = _CalendarCard(
      now: now,
      today: today,
      selectedDate: _selectedDate,
      focusedMonth: _focusedMonth,
      span: _span,
      personalByDay: personalByDay,
      groupByDay: groupByDay,
      onSelectDate: _selectDate,
      onShiftPeriod: _shiftPeriod,
      onJumpToday: _jumpToday,
      onSpanChanged: (span) {
        setState(() => _span = span);
      },
    );

    final agendaSection = _AgendaSection(
      selectedDate: _selectedDate,
      now: now,
      personalTasks: selectedPersonal,
      groupTasks: selectedGroup,
      onAddForDay: () {
        final target = DeadlinePicker.endOfDay(_selectedDate);

        TaskEditorSheet.show(
          context,
          initialDueAt: target,
        );
      },
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 780;

        if (wide) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              8,
              16,
              104,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: calendarCard,
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 6,
                  child: agendaSection,
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                8,
                16,
                0,
              ),
              child: calendarCard,
            ),
            const SizedBox(height: 12),
            agendaSection,
            const SizedBox(height: 104),
          ],
        );
      },
    );
  }
}

// ============================================================
// CALENDAR CARD
// ============================================================

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({
    required this.now,
    required this.today,
    required this.selectedDate,
    required this.focusedMonth,
    required this.span,
    required this.personalByDay,
    required this.groupByDay,
    required this.onSelectDate,
    required this.onShiftPeriod,
    required this.onJumpToday,
    required this.onSpanChanged,
  });

  final DateTime now;
  final DateTime today;
  final DateTime selectedDate;
  final DateTime focusedMonth;
  final _CalendarSpan span;

  final Map<DateTime, List<PersonalTask>> personalByDay;

  final Map<DateTime, List<(TaskGroup, GroupTask)>> groupByDay;

  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<int> onShiftPeriod;
  final VoidCallback onJumpToday;
  final ValueChanged<_CalendarSpan> onSpanChanged;

  static const _weekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  List<DateTime?> _monthCells() {
    final first = DateTime(
      focusedMonth.year,
      focusedMonth.month,
      1,
    );

    final daysInMonth = DateTime(
      focusedMonth.year,
      focusedMonth.month + 1,
      0,
    ).day;

    final leadingBlanks = first.weekday - 1;
    final total = leadingBlanks + daysInMonth;
    final rows = (total / 7).ceil();

    return [
      for (var i = 0; i < rows * 7; i++)
        if (i < leadingBlanks ||
            i >= leadingBlanks + daysInMonth)
          null
        else
          DateTime(
            focusedMonth.year,
            focusedMonth.month,
            i - leadingBlanks + 1,
          ),
    ];
  }

  List<DateTime> _weekCells() {
    final monday = selectedDate.subtract(
      Duration(days: selectedDate.weekday - 1),
    );

    return [
      for (var i = 0; i < 7; i++)
        monday.add(Duration(days: i)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final urgency = UrgencyColors.on(context);

    final isCurrentPeriod = span == _CalendarSpan.month
        ? focusedMonth.year == today.year &&
            focusedMonth.month == today.month
        : DueFormat.isSameDay(selectedDate, today);

    final cells = span == _CalendarSpan.month
        ? _monthCells()
        : _weekCells().cast<DateTime?>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          14,
          14,
          14,
          12,
        ),
        child: Column(
          children: [
            // MONTH HEADER
            Row(
              children: [
                Expanded(
                  child: Text(
                    _capitalize(
                      DueFormat.monthYear(
                        span == _CalendarSpan.month
                            ? focusedMonth
                            : selectedDate,
                      ),
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

                if (!isCurrentPeriod)
                  TextButton(
                    onPressed: onJumpToday,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                      ),
                    ),
                    child: const Text('Hari ini'),
                  ),

                IconButton(
                  tooltip: 'Sebelumnya',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onShiftPeriod(-1),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                  ),
                ),

                IconButton(
                  tooltip: 'Berikutnya',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => onShiftPeriod(1),
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // WEEKDAY LABELS
            Row(
              children: [
                for (final label in _weekdays)
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 6),

            // CALENDAR GRID
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 1,
                ),
                itemCount: cells.length,
                itemBuilder: (context, index) {
                  final date = cells[index];

                  if (date == null) {
                    return const SizedBox.shrink();
                  }

                  final isToday =
                      DueFormat.isSameDay(date, today);

                  final isSelected =
                      DueFormat.isSameDay(date, selectedDate);

                  final pTasks =
                      personalByDay[date] ?? const [];

                  final gTasks =
                      groupByDay[date] ?? const [];

                  final dots = <Color>[];

                  for (final task in pTasks) {
                    if (dots.length >= 3) break;

                    final urgencyLevel =
                        task.isUnsubmittedClosed(now)
                            ? Urgency.none
                            : DueFormat.urgencyOf(
                                task.dueAt,
                                done: task.isCompleted,
                                now: now,
                              );

                    dots.add(
                      task.isCompleted
                          ? scheme.outline
                          : urgency.of(urgencyLevel).stripe,
                    );
                  }

                  for (final item in gTasks) {
                    if (dots.length >= 3) break;

                    final task = item.$2;

                    final urgencyLevel =
                        DueFormat.urgencyOf(
                      task.dueAt,
                      done: task.isCompleted,
                      now: now,
                    );

                    dots.add(
                      task.isCompleted
                          ? scheme.outline
                          : urgency.of(urgencyLevel).stripe,
                    );
                  }

                  return Material(
                    color: isSelected
                        ? scheme.primary
                        : isToday
                            ? scheme.primaryContainer.withValues(
                                alpha: 0.55,
                              )
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => onSelectDate(date),
                      child: Container(
                        decoration:
                            isToday && !isSelected
                                ? BoxDecoration(
                                    borderRadius:
                                        BorderRadius.circular(12),
                                    border: Border.all(
                                      color: scheme.primary,
                                      width: 1.4,
                                    ),
                                  )
                                : null,
                        child: Column(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Text(
                              '${date.day}',
                              style: theme.textTheme.labelLarge
                                  ?.copyWith(
                                fontSize: 13.5,
                                fontWeight:
                                    isSelected || isToday
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                color: isSelected
                                    ? scheme.onPrimary
                                    : isToday
                                        ? scheme.primary
                                        : scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            SizedBox(
                              height: 5,
                              child: dots.isEmpty
                                  ? null
                                  : Row(
                                      mainAxisSize:
                                          MainAxisSize.min,
                                      children: [
                                        for (var i = 0;
                                            i < dots.length;
                                            i++) ...[
                                          if (i > 0)
                                            const SizedBox(
                                              width: 2.5,
                                            ),
                                          Container(
                                            width: 5,
                                            height: 5,
                                            decoration:
                                                BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: isSelected
                                                  ? scheme.onPrimary
                                                      .withValues(
                                                      alpha: 0.9,
                                                    )
                                                  : dots[i],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            // CALENDAR VIEW SWITCHER
            Align(
              alignment: Alignment.centerRight,
              child: SegmentedButton<_CalendarSpan>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: _CalendarSpan.week,
                    label: Text('Minggu'),
                  ),
                  ButtonSegment(
                    value: _CalendarSpan.month,
                    label: Text('Bulan'),
                  ),
                ],
                selected: {span},
                onSelectionChanged: (selection) {
                  onSpanChanged(selection.first);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;

    return value[0].toUpperCase() + value.substring(1);
  }
}

// ============================================================
// AGENDA SECTION
// ============================================================

class _AgendaSection extends StatelessWidget {
  const _AgendaSection({
    required this.selectedDate,
    required this.now,
    required this.personalTasks,
    required this.groupTasks,
    required this.onAddForDay,
  });

  final DateTime selectedDate;
  final DateTime now;

  final List<PersonalTask> personalTasks;
  final List<(TaskGroup, GroupTask)> groupTasks;

  final VoidCallback onAddForDay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final total = personalTasks.length + groupTasks.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // AGENDA HEADER
        Padding(
          padding: const EdgeInsets.fromLTRB(
            20,
            4,
            16,
            8,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DueFormat.longDate(selectedDate),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      total == 0
                          ? 'Tidak ada tugas'
                          : '$total tugas',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              FilledButton.tonalIcon(
                onPressed: onAddForDay,
                icon: const Icon(
                  Icons.add_rounded,
                  size: 18,
                ),
                label: const Text('Jadwalkan'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                  ),
                ),
              ),
            ],
          ),
        ),

        // EMPTY STATE
        if (total == 0)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      size: 22,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tidak ada tugas pada tanggal ini.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )

        // TASK LIST
        else ...[
          for (final task in personalTasks)
            TaskTile(
              key: ValueKey('cal-${task.id}'),
              task: task,
              now: now,
            ),

          for (final item in groupTasks)
            _CalendarGroupTaskTile(
              group: item.$1,
              task: item.$2,
              now: now,
            ),
        ],
      ],
    );
  }
}

// ============================================================
// GROUP TASK TILE
// ============================================================

class _CalendarGroupTaskTile extends StatelessWidget {
  const _CalendarGroupTaskTile({
    required this.group,
    required this.task,
    required this.now,
  });

  final TaskGroup group;
  final GroupTask task;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final urgencyLevel = DueFormat.urgencyOf(
      task.dueAt,
      done: task.isCompleted,
      now: now,
    );

    final style = UrgencyColors.on(context).of(urgencyLevel);

    final countdown = DueFormat.countdown(
      task.dueAt,
      done: task.isCompleted,
      now: now,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 4,
      ),
      child: Card(
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              GroupDetailScreen.route(group.id),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: style.stripe,
                  width: 4,
                ),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(
              14,
              12,
              14,
              12,
            ),
            child: Row(
              children: [
                Icon(
                  task.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.groups_rounded,
                  size: 20,
                  color: task.isCompleted
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: task.isCompleted
                              ? scheme.onSurfaceVariant
                              : null,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        group.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                if (countdown.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Text(
                    countdown,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: style.foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
