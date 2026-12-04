
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/common.dart';
import '../../domain/models/course.dart';
import '../../domain/models/personal_task.dart';
import '../../providers.dart';
import '../dashboard/task_editor_sheet.dart';
import '../moodle/moodle_web_screen.dart';
import '../tasks/task_tile.dart';
import 'courses_screen.dart';

enum _CourseTaskFilter { all, assign, quiz }

class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen({super.key, required this.courseId});

  final String courseId;

  static Route<void> route(String courseId) => MaterialPageRoute(
        builder: (_) => CourseDetailScreen(courseId: courseId),
      );

  @override
  ConsumerState<CourseDetailScreen> createState() =>
      _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen> {
  bool _showDone = false;
  bool _showMissed = true;
  _CourseTaskFilter _filter = _CourseTaskFilter.all;

  @override
  Widget build(BuildContext context) {
    final coursesAsync = ref.watch(coursesProvider);
    final courses = coursesAsync.valueOrNull;

    if (courses == null) {
      return Scaffold(
        appBar: AppBar(),
        body: coursesAsync.hasError
            ? ErrorState(
                title: 'Matkul gagal dimuat',
                error: coursesAsync.error!,
                onRetry: () => ref.invalidate(coursesProvider),
              )
            : const Center(
                child: CircularProgressIndicator(),
              ),
      );
    }

    final course = courses.where((c) => c.id == widget.courseId).firstOrNull;

    if (course == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.school_outlined,
          title: 'Matkul tidak ditemukan',
          message: 'Mata kuliah mungkin sudah dihapus.',
          actions: [
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kembali'),
            ),
          ],
        ),
      );
    }

    final account = ref.watch(moodleAccountProvider).valueOrNull;
    final all = ref.watch(personalTasksProvider).valueOrNull ?? const [];

    final mine = all.where((t) => t.courseId == course.id).toList();
    final hasQuizzes = mine.any((t) => t.isQuiz);

    final filtered = mine.where((task) {
      return switch (_filter) {
        _CourseTaskFilter.all => true,
        _CourseTaskFilter.assign => !task.isQuiz,
        _CourseTaskFilter.quiz => task.isQuiz,
      };
    }).toList();

    final engine = ref.watch(priorityEngineProvider);
    final sorted = engine.sortTasks(filtered);

    final now = DateTime.now();

    final open = sorted
        .where((t) => t.statusAt(now) == TaskStatus.open)
        .toList();

    final missed = sorted
        .where((t) => t.statusAt(now) == TaskStatus.missed)
        .toList();

    final done = sorted
        .where((t) => t.statusAt(now) == TaskStatus.done)
        .toList();

    final totalDone = mine
        .where((t) => t.statusAt(now) == TaskStatus.done)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          course.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (course.isMoodle && course.url != null)
            IconButton(
              tooltip: 'Buka di Moodle',
              icon: const Icon(Icons.open_in_new_rounded),
              onPressed: () => MoodleWebScreen.open(
                context,
                course.url,
                title: course.name,
              ),
            ),
          if (!course.isMoodle)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'rename') {
                  showCourseNameSheet(
                    context,
                    ref,
                    course: course,
                  );
                } else if (value == 'delete') {
                  _confirmDelete(course, mine.length);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: Text('Ubah nama'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Hapus matkul'),
                ),
              ],
            ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 920,
        child: RefreshIndicator(
          onRefresh: () async {
            if (course.isMoodle && account != null) {
              await syncMoodleWithFeedback(context, ref);
            }
          },
          notificationPredicate: (_) =>
              course.isMoodle && account != null,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 104),
            children: [
              _Summary(
                total: mine.length,
                done: totalDone,
              ),

              if (hasQuizzes) ...[
                const SizedBox(height: 12),
                FilterPillBar<_CourseTaskFilter>(
                  items: const [
                    (_CourseTaskFilter.all, 'Semua', null),
                    (
                      _CourseTaskFilter.assign,
                      'Tugas',
                      Icons.assignment_outlined,
                    ),
                    (
                      _CourseTaskFilter.quiz,
                      'Kuis',
                      Icons.quiz_outlined,
                    ),
                  ],
                  selected: _filter,
                  onSelected: (filter) {
                    setState(() => _filter = filter);
                  },
                ),
              ],

              // No tasks in this course
              if (mine.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: EmptyState(
                    icon: Icons.assignment_outlined,
                    title: 'Belum ada tugas',
                    message: 'Tambahkan tugas untuk mata kuliah ini.',
                    actions: [
                      FilledButton.icon(
                        onPressed: () => TaskEditorSheet.show(
                          context,
                          initialCourse: course.name,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Tambah tugas'),
                      ),
                    ],
                  ),
                )

              // No tasks match the selected filter
              else if (sorted.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 32),
                  child: EmptyState(
                    icon: Icons.filter_list_off_rounded,
                    title: 'Tidak ada tugas',
                    message: _filter == _CourseTaskFilter.quiz
                        ? 'Belum ada kuis untuk mata kuliah ini.'
                        : 'Belum ada tugas biasa untuk mata kuliah ini.',
                    actions: [
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _filter = _CourseTaskFilter.all;
                          });
                        },
                        child: const Text('Tampilkan semua'),
                      ),
                    ],
                  ),
                ),

              // Upcoming tasks
              if (open.isNotEmpty) ...[
                SectionLabel(
                  'Akan datang',
                  count: open.length,
                ),
                for (final task in open)
                  TaskTile(
                    key: ValueKey(task.id),
                    task: task,
                    now: now,
                    showCourse: false,
                  ),
              ],

              // Missed tasks
              if (missed.isNotEmpty) ...[
                SectionLabel(
                  'Tidak kumpul',
                  count: missed.length,
                  expanded: _showMissed,
                  onToggle: () {
                    setState(() => _showMissed = !_showMissed);
                  },
                ),
                AnimatedCollapsible(
                  expanded: _showMissed,
                  animate: missed.length <= 8,
                  child: Column(
                    children: [
                      for (final task in missed)
                        TaskTile(
                          key: ValueKey(task.id),
                          task: task,
                          now: now,
                          showCourse: false,
                        ),
                    ],
                  ),
                ),
              ],

              // Completed tasks
              if (done.isNotEmpty) ...[
                SectionLabel(
                  'Selesai',
                  count: done.length,
                  expanded: _showDone,
                  onToggle: () {
                    setState(() => _showDone = !_showDone);
                  },
                ),
                AnimatedCollapsible(
                  expanded: _showDone,
                  animate: done.length <= 8,
                  child: Column(
                    children: [
                      for (final task in done)
                        TaskTile(
                          key: ValueKey(task.id),
                          task: task,
                          now: now,
                          showCourse: false,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      floatingActionButton: mine.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => TaskEditorSheet.show(
                context,
                initialCourse: course.name,
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tugas'),
            ),
    );
  }

  Future<void> _confirmDelete(Course course, int taskCount) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Hapus ${course.name}?'),
        content: Text(
          taskCount == 0
              ? 'Matkul ini belum punya tugas.'
              : '$taskCount tugas akan dilepas dari matkul ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    Navigator.pop(context);
    await ref.read(coursesProvider.notifier).deleteCourse(course);
  }
}

/// Minimal course progress summary.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.total,
    required this.done,
  });

  final int total;
  final int done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = total == 0 ? 0.0 : done / total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              ProgressRing(
                value: progress,
                size: 62,
                stroke: 6,
                child: Text(
                  '${(progress * 100).round()}%',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      total == 0
                          ? 'Belum ada tugas'
                          : '$done dari $total tugas selesai',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (total > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Progres penyelesaian tugas',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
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
  }
}
