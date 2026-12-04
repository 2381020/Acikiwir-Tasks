
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/due_format.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models/personal_task.dart';
import '../../providers.dart';
import '../dashboard/task_editor_sheet.dart';

/// Toggles done/undone; offers undo after completing. Quizzes follow Moodle.
Future<void> toggleTaskWithUndo(
  BuildContext context,
  WidgetRef ref,
  PersonalTask task,
) async {
  final notifier = ref.read(personalTasksProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);

  if (!task.completionIsManual) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Status kuis mengikuti Moodle: selesai setelah dikerjakan atau saat ditutup.',
          ),
        ),
      );
    return;
  }

  final updated = await notifier.toggleComplete(task);
  if (!updated.isCompleted) return;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Selesai: ${task.title}'),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => notifier.toggleComplete(updated),
        ),
      ),
    );
}

/// Deletes a manual task or hides a Moodle one; offers undo either way.
Future<void> removeTaskWithUndo(
  BuildContext context,
  WidgetRef ref,
  PersonalTask task,
) async {
  final notifier = ref.read(personalTasksProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);

  await notifier.deleteTask(task);

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          task.isQuiz
              ? 'Kuis disembunyikan'
              : task.isMoodle
                  ? 'Tugas Moodle disembunyikan'
                  : 'Tugas dihapus',
        ),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => notifier.restoreTask(task),
        ),
      ),
    );
}

/// Task card with a clear title, course, deadline and urgency badge.
/// Swipe right to complete, left to delete or hide Moodle tasks.
class TaskTile extends ConsumerWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.now,
    this.showCourse = true,
  });

  final PersonalTask task;
  final DateTime now;
  final bool showCourse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Closed on Moodle and never submitted: not "late", just missed.
    final closed = task.isUnsubmittedClosed(now);

    final urgency = closed
        ? Urgency.none
        : DueFormat.urgencyOf(
            task.dueAt,
            done: task.isCompleted,
            now: now,
          );

    final style = UrgencyColors.on(context).of(urgency);

    final countdown = closed
        ? 'Tidak kumpul'
        : DueFormat.countdown(
            task.dueAt,
            done: task.isCompleted,
            now: now,
          );

    final isOverdue = urgency == Urgency.overdue && !closed;
    final isCompleted = task.isCompleted;
    final hasCourse = showCourse && task.course.isNotEmpty;

    final stripeColor = style.stripe;

    void onToggle() => toggleTaskWithUndo(context, ref, task);

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 6,
        ),
        child: Dismissible(
          key: ValueKey('swipe-${task.id}'),
          direction: task.completionIsManual
              ? DismissDirection.horizontal
              : DismissDirection.endToStart,
          background: _SwipeBackground(
            alignment: Alignment.centerLeft,
            color: scheme.primary,
            foreground: scheme.onPrimary,
            icon: isCompleted
                ? Icons.undo_rounded
                : Icons.check_rounded,
            label: isCompleted ? 'Belum selesai' : 'Selesai',
          ),
          secondaryBackground: _SwipeBackground(
            alignment: Alignment.centerRight,
            color: task.isMoodle ? scheme.secondary : scheme.error,
            foreground:
                task.isMoodle ? scheme.onSecondary : scheme.onError,
            icon: task.isMoodle
                ? Icons.visibility_off_outlined
                : Icons.delete_outline_rounded,
            label: task.isMoodle ? 'Sembunyikan' : 'Hapus',
          ),
          onDismissed: (direction) {
            if (direction == DismissDirection.startToEnd) {
              onToggle();
            } else {
              removeTaskWithUndo(context, ref, task);
            }
          },
          child: Card(
            margin: EdgeInsets.zero,
            elevation: 1,
            color: scheme.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.35),
              ),
            ),
            child: InkWell(
              onTap: () => TaskEditorSheet.show(
                context,
                task: task,
              ),
              child: Stack(
                children: [
                  // Subtle decorative accent at the bottom-right.
                  Positioned(
                    right: -35,
                    bottom: -55,
                    child: IgnorePointer(
                      child: Container(
                        width: 140,
                        height: 100,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(100),
                          color: stripeColor.withValues(alpha: 0.07),
                        ),
                      ),
                    ),
                  ),

                  // Main card content.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Colored stripe on the left.
                      Container(
                        width: 6,
                        height: 150,
                        decoration: BoxDecoration(
                          color: stripeColor,
                        ),
                      ),

                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            12,
                            14,
                            10,
                            14,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Task icon.
                              _TaskLeadingIcon(
                                task: task,
                                color: stripeColor,
                              ),

                              const SizedBox(width: 10),

                              // Task information.
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      task.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        height: 1.25,
                                        color: isCompleted
                                            ? scheme.onSurfaceVariant
                                            : scheme.onSurface,
                                        decoration: isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                        decorationColor:
                                            scheme.onSurfaceVariant,
                                      ),
                                    ),

                                    if (hasCourse) ...[
                                      const SizedBox(height: 9),
                                      Tag(task.course),
                                    ],

                                    if (task.dueAt != null) ...[
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.calendar_today_rounded,
                                            size: 17,
                                            color:
                                                scheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 7),
                                          Expanded(
                                            child: Text(
                                              DueFormat.dueText(
                                                task.dueAt!,
                                                now: now,
                                              ),
                                              maxLines: 2,
                                              overflow:
                                                  TextOverflow.ellipsis,
                                              style: theme
                                                  .textTheme.bodyMedium
                                                  ?.copyWith(
                                                color: scheme
                                                    .onSurfaceVariant,
                                                fontWeight:
                                                    FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],

                                    if (task.isMoodle ||
                                        task.notes.isNotEmpty ||
                                        (task.isSubmitted &&
                                            !task.isCompleted)) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 5,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          if (task.isMoodle)
                                            SourceBadge.moodle(
                                              compact: true,
                                              isQuiz: task.isQuiz,
                                            ),
                                          if (task.notes.isNotEmpty)
                                            Tooltip(
                                              message:
                                                  'Ada catatan pribadi',
                                              child: Icon(
                                                Icons
                                                    .sticky_note_2_outlined,
                                                size: 16,
                                                color: scheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          if (task.isSubmitted &&
                                              !task.isCompleted)
                                            const SubmittedMark(),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              const SizedBox(width: 6),

                              // Right side: urgency badge and detail arrow.
                              SizedBox(
                                width: 104,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (countdown.isNotEmpty &&
                                        !(task.isQuiz &&
                                            task.isCompleted))
                                      _UrgencyBadge(
                                        label: countdown,
                                        color: isOverdue
                                            ? scheme.error
                                            : closed
                                                ? scheme
                                                    .onSurfaceVariant
                                                : style.foreground,
                                        background: isOverdue
                                            ? scheme.errorContainer
                                            : style.background,
                                      ),

                                    if (task.isSubmitted &&
                                        !task.isCompleted) ...[
                                      const SizedBox(height: 5),
                                      const SubmittedMark(),
                                    ],

                                    if (task.isQuiz)
                                      QuizMark(task: task),

                                    const SizedBox(height: 18),

                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: scheme
                                            .surfaceContainerHighest
                                            .withValues(alpha: 0.7),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.chevron_right_rounded,
                                        size: 23,
                                        color:
                                            scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon container on the left side of the task card.
class _TaskLeadingIcon extends StatelessWidget {
  const _TaskLeadingIcon({
    required this.task,
    required this.color,
  });

  final PersonalTask task;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final IconData icon = task.isQuiz
        ? Icons.quiz_outlined
        : task.isMoodle
            ? Icons.assignment_outlined
            : Icons.description_outlined;

    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        icon,
        size: 29,
        color: color,
      ),
    );
  }
}

/// Urgency badge on the right side.
class _UrgencyBadge extends StatelessWidget {
  const _UrgencyBadge({
    required this.label,
    required this.color,
    required this.background,
  });

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      constraints: const BoxConstraints(maxWidth: 104),
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: background.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.access_time_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small "Terkumpul" marker for Moodle tasks already submitted.
class SubmittedMark extends StatelessWidget {
  const SubmittedMark({super.key});

  @override
  Widget build(BuildContext context) {
    final color =
        UrgencyColors.on(context).of(Urgency.later).foreground;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.task_alt_rounded,
          size: 15,
          color: color,
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            'Terkumpul',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}

/// Trailing quiz state: grade, "Terlewat" or "Dikerjakan".
class QuizMark extends StatelessWidget {
  const QuizMark({
    super.key,
    required this.task,
  });

  final PersonalTask task;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = UrgencyColors.on(context);
    final info = QuizInfo.of(task);

    final String label;
    final Color color;

    if (task.submissionStatus == 'finished' &&
        info.grade != null) {
      final grade = info.grade!;

      final gradeText = (grade == grade.roundToDouble()
              ? grade.toStringAsFixed(0)
              : grade.toStringAsFixed(1))
          .replaceAll('.', ',');

      final max = info.maxGrade;

      label = max == null
          ? 'Nilai $gradeText'
          : '$gradeText/${max == max.roundToDouble() ? max.toStringAsFixed(0) : max}';

      color = theme.colorScheme.primary;
    } else if (task.submissionStatus == 'finished') {
      label = 'Dikerjakan';
      color = colors.of(Urgency.later).foreground;
    } else if (task.isMissedQuiz) {
      label = 'Terlewat';
      color = colors.of(Urgency.overdue).foreground;
    } else if (task.submissionStatus == 'inprogress') {
      label = 'Berlangsung';
      color = colors.of(Urgency.soon).foreground;
    } else {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.end,
        style: theme.textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Background shown when swiping a task.
class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.alignment,
    required this.color,
    required this.foreground,
    required this.icon,
    required this.label,
  });

  final Alignment alignment;
  final Color color;
  final Color foreground;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final children = [
      Icon(
        icon,
        color: foreground,
      ),
      const SizedBox(width: 8),
      Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: foreground,
            ),
      ),
    ];

    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: alignment == Alignment.centerLeft
            ? children
            : children.reversed.toList(),
      ),
    );
  }
}
