import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/due_format.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/models/personal_task.dart';
import '../../providers.dart';
import '../courses/courses_screen.dart';
import '../tasks/task_tile.dart';
import 'academic_calendar_view.dart';
import 'task_editor_sheet.dart';

enum _DashboardMode { list, schedule }

enum _TaskFilter { all, urgent, moodle, quiz, manual }

class PriorityDashboardScreen extends ConsumerStatefulWidget {
  const PriorityDashboardScreen({super.key});

  @override
  ConsumerState<PriorityDashboardScreen> createState() =>
      _PriorityDashboardScreenState();
}

class _PriorityDashboardScreenState
    extends ConsumerState<PriorityDashboardScreen> {
  _DashboardMode _mode = _DashboardMode.list;
  _TaskFilter _filter = _TaskFilter.all;

  final _searchController = TextEditingController();
  String _query = '';

  bool _showDone = false;
  bool _showMissed = false;

  PersonalTasksNotifier get _notifier =>
      ref.read(personalTasksProvider.notifier);

  @override
  void initState() {
    super.initState();

    _searchController.addListener(() {
      final next = _searchController.text.trim().toLowerCase();

      if (next != _query) {
        setState(() => _query = next);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PersonalTask> _applyFilter(
    List<PersonalTask> tasks,
    DateTime now,
  ) {
    return tasks.where((t) {
      if (_query.isNotEmpty) {
        final matchTitle = t.title.toLowerCase().contains(_query);
        final matchCourse = t.course.toLowerCase().contains(_query);
        final matchNotes = t.notes.toLowerCase().contains(_query);

        if (!matchTitle && !matchCourse && !matchNotes) {
          return false;
        }
      }

      return switch (_filter) {
        _TaskFilter.all => true,
        _TaskFilter.urgent => t.statusAt(now) == TaskStatus.open &&
            const {
              Urgency.overdue,
              Urgency.today,
              Urgency.soon,
            }.contains(
              DueFormat.urgencyOf(t.dueAt, now: now),
            ),
        _TaskFilter.moodle => t.isMoodle,
        _TaskFilter.quiz => t.isQuiz,
        _TaskFilter.manual => !t.isMoodle,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(personalTasksProvider);
    final tasks = tasksAsync.valueOrNull;
    final topInset = MediaQuery.viewPaddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemStatusBarContrastEnforced: false,
      ),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        body: SafeArea(
          top: false,
          bottom: false,
          child: ResponsiveCenter(
            maxWidth: 960,
            child: tasks == null
                ? (tasksAsync.hasError
                    ? ErrorState(
                        title: 'Tugas gagal dimuat',
                        error: tasksAsync.error!,
                        onRetry: () => ref.invalidate(personalTasksProvider),
                      )
                    : const Center(
                        child: CircularProgressIndicator(),
                      ))
                : _buildBody(context, tasks, topInset),
          ),
        ),
        floatingActionButton: null,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<PersonalTask> allTasks,
    double topInset,
  ) {
    final now = DateTime.now();
    final account = ref.watch(moodleAccountProvider).valueOrNull;

    final filtered = _applyFilter(allTasks, now);

    final hasActiveFilter = _filter != _TaskFilter.all || _query.isNotEmpty;

    final incomplete =
        filtered.where((t) => t.statusAt(now) == TaskStatus.open).toList();

    final missed =
        filtered.where((t) => t.statusAt(now) == TaskStatus.missed).toList();

    final done =
        filtered.where((t) => t.statusAt(now) == TaskStatus.done).toList();

    final manual = incomplete.any((t) => t.manualOrder != null);
    final canReorder = !hasActiveFilter;

    final sections = <(String, Color?, List<PersonalTask>)>[];
    final urgency = UrgencyColors.on(context);

    if (manual) {
      sections.add(('Urutan kamu', null, incomplete));
    } else {
      for (final u in [
        Urgency.overdue,
        Urgency.today,
        Urgency.soon,
        Urgency.later,
        Urgency.none,
      ]) {
        final items = incomplete
            .where(
              (t) => DueFormat.urgencyOf(t.dueAt, now: now) == u,
            )
            .toList();

        if (items.isEmpty) continue;

        final color = u == Urgency.overdue ? urgency.of(u).foreground : null;

        sections.add((
          DueFormat.sectionTitle(u),
          color,
          items,
        ));
      }
    }

    void reorder(int section, int oldIndex, int newIndex) {
      final order = [
        for (final s in sections) ...s.$3,
      ];

      final offset =
          sections.take(section).fold<int>(0, (sum, s) => sum + s.$3.length);

      if (newIndex == oldIndex) return;

      final moved = order.removeAt(offset + oldIndex);
      order.insert(offset + newIndex, moved);

      _notifier.updateManualOrder([
        ...order,
        ...missed,
        ...done,
      ]);
    }

    final hasMoodle = allTasks.any((t) => t.isMoodle);
    final hasQuizzes = allTasks.any((t) => t.isQuiz);
    final hasManual = allTasks.any((t) => !t.isMoodle);

    return RefreshIndicator(
      onRefresh: () async {
        if (account != null) {
          await syncMoodleWithFeedback(context, ref);
        }
      },
      notificationPredicate: (_) => account != null,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _DashboardHeaderDelegate(
              now: now,
              topInset: topInset,
            ),
          ),
          if (allTasks.isNotEmpty)
            SliverToBoxAdapter(
              child: _ControlsBar(
                mode: _mode,
                onModeChanged: (m) {
                  setState(() => _mode = m);
                },
                searchController: _searchController,
                filter: _filter,
                onFilterChanged: (f) {
                  setState(() => _filter = f);
                },
                hasMoodle: hasMoodle,
                hasQuizzes: hasQuizzes,
                hasManual: hasManual,
              ),
            ),
          if (allTasks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.edit_note_rounded,
                title: 'Belum ada tugas',
                message: 'Catat tugas pertamamu: cukup judul dan tenggat. '
                    'Pengingat H-3 dan H-1 dipasang otomatis.',
                actions: [
                  FilledButton.icon(
                    onPressed: () => TaskEditorSheet.show(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Catat tugas'),
                  ),
                ],
              ),
            )
          else if (_mode == _DashboardMode.schedule)
            SliverToBoxAdapter(
              child: AcademicCalendarView(
                tasks: filtered,
                now: now,
              ),
            )
          else if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.filter_list_off_rounded,
                title: 'Tidak ada tugas yang cocok',
                message: 'Ubah kata kunci pencarian atau pilih filter lain.',
                actions: [
                  FilledButton.tonalIcon(
                    onPressed: () {
                      _searchController.clear();

                      setState(() {
                        _filter = _TaskFilter.all;
                      });
                    },
                    icon: const Icon(Icons.clear_all_rounded),
                    label: const Text('Reset filter'),
                  ),
                ],
              ),
            )
          else ...[
            if (manual && canReorder)
              SliverToBoxAdapter(
                child: _ManualOrderBanner(
                  onReset: _resetOrder,
                ),
              ),
            if (incomplete.isEmpty && missed.isEmpty && !hasActiveFilter)
              const SliverToBoxAdapter(
                child: _AllClear(),
              ),
            for (var s = 0; s < sections.length; s++) ...[
              SliverToBoxAdapter(
                child: SectionLabel(
                  sections[s].$1,
                  count: sections[s].$3.length,
                  color: sections[s].$2,
                ),
              ),
              if (canReorder)
                SliverReorderableList(
                  itemCount: sections[s].$3.length,
                  onReorderItem: (a, b) => reorder(s, a, b),
                  proxyDecorator: _liftWhileDragging,
                  itemBuilder: (context, i) {
                    final task = sections[s].$3[i];

                    return ReorderableDelayedDragStartListener(
                      key: ValueKey(task.id),
                      index: i,
                      child: TaskTile(
                        task: task,
                        now: now,
                      ),
                    );
                  },
                )
              else
                SliverList.builder(
                  itemCount: sections[s].$3.length,
                  itemBuilder: (context, i) {
                    final task = sections[s].$3[i];

                    return TaskTile(
                      key: ValueKey(task.id),
                      task: task,
                      now: now,
                    );
                  },
                ),
            ],
            if (missed.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionLabel(
                  'Tidak kumpul',
                  count: missed.length,
                  expanded: _showMissed,
                  onToggle: () {
                    setState(() => _showMissed = !_showMissed);
                  },
                ),
              ),
              if (_showMissed)
                SliverList.builder(
                  itemCount: missed.length,
                  itemBuilder: (context, i) {
                    final task = missed[i];

                    return TaskTile(
                      key: ValueKey(task.id),
                      task: task,
                      now: now,
                    );
                  },
                ),
            ],
            if (done.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: SectionLabel(
                  'Selesai',
                  count: done.length,
                  expanded: _showDone,
                  onToggle: () {
                    setState(() => _showDone = !_showDone);
                  },
                ),
              ),
              if (_showDone)
                SliverList.builder(
                  itemCount: done.length,
                  itemBuilder: (context, i) {
                    final task = done[i];

                    return TaskTile(
                      key: ValueKey(task.id),
                      task: task,
                      now: now,
                    );
                  },
                ),
            ],
            const SliverToBoxAdapter(
              child: SizedBox(height: 104),
            ),
          ],
        ],
      ),
    );
  }

  Widget _liftWhileDragging(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = Curves.easeOut.transform(animation.value);

        return Transform.scale(
          scale: lerpDouble(1, 1.02, t)!,
          child: Material(
            color: Colors.transparent,
            elevation: lerpDouble(0, 8, t)!,
            shadowColor: Colors.black38,
            borderRadius: BorderRadius.circular(16),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  Future<void> _resetOrder() async {
    await _notifier.resetToAutomaticOrder();

    if (!mounted) return;

    showAppSnack(
      context,
      'Tugas kembali diurutkan berdasarkan tenggat.',
    );
  }
}

// ============================================================
// DYNAMIC COLLAPSING HEADER
// ============================================================

class _DashboardHeaderDelegate extends SliverPersistentHeaderDelegate {
  _DashboardHeaderDelegate({
    required this.now,
    required this.topInset,
  });

  final DateTime now;
  final double topInset;

  @override
  double get minExtent => 80 + topInset;

  @override
  double get maxExtent => 196 + topInset;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final progress = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);

    return _Header(
      now: now,
      progress: progress,
      topInset: topInset,
    );
  }

  @override
  bool shouldRebuild(
    covariant _DashboardHeaderDelegate oldDelegate,
  ) {
    return oldDelegate.now.hour != now.hour ||
        oldDelegate.now.day != now.day ||
        oldDelegate.topInset != topInset;
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.now,
    required this.progress,
    required this.topInset,
  });

  final DateTime now;
  final double progress;
  final double topInset;

  String get _greeting {
    final hour = now.hour;

    if (hour >= 5 && hour < 11) return 'Selamat Pagi!';
    if (hour >= 11 && hour < 15) return 'Selamat Siang!';
    if (hour >= 15 && hour < 18) return 'Selamat Sore!';

    return 'Selamat Malam!';
  }

  String get _backgroundAsset {
    final hour = now.hour;

    if (hour >= 5 && hour < 11) {
      return 'assets/images/header_pagi.png';
    }

    if (hour >= 11 && hour < 15) {
      return 'assets/images/header_siang.png';
    }

    if (hour >= 15 && hour < 18) {
      return 'assets/images/header_sore.png';
    }

    return 'assets/images/header_malam.png';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final moodleAccount = ref.watch(moodleAccountProvider).valueOrNull;
    final syncing = ref.watch(moodleSyncingProvider);

    final foreground = Color.lerp(
      Colors.white,
      scheme.onSurface,
      progress,
    )!;

    final secondaryForeground = Color.lerp(
      Colors.white.withValues(alpha: 0.85),
      scheme.onSurfaceVariant,
      progress,
    )!;

    Widget syncButton() {
      if (moodleAccount == null) {
        return const SizedBox.shrink();
      }

      return IconButton(
        tooltip: 'Sinkronkan Moodle',
        visualDensity: VisualDensity.compact,
        color: foreground,
        onPressed: syncing ? null : () => syncMoodleWithFeedback(context, ref),
        icon: syncing
            ? SizedBox(
                width: 19,
                height: 19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              )
            : const Icon(Icons.sync_rounded),
      );
    }

    return ClipRect(
      child: ColoredBox(
        color: scheme.surface,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // BACKGROUND IMAGE
            Positioned.fill(
              child: Opacity(
                opacity: 1 - progress,
                child: Image.asset(
                  _backgroundAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                ),
              ),
            ),

            // OVERLAY TIPIS UNTUK KETERBACAAN TEKS
            Opacity(
              opacity: (1 - progress) * 0.12,
              child: const ColoredBox(
                color: Colors.black,
              ),
            ),

            // EXPANDED HEADER
            if (progress < 0.5)
              Opacity(
                opacity: 1 - (progress * 2),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    topInset + 10,
                    12,
                    20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              DueFormat.longDate(now),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: secondaryForeground,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          syncButton(),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        _greeting,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Siap menyelesaikan tugas hari ini?',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: secondaryForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // COLLAPSED HEADER
            if (progress >= 0.5)
              Opacity(
                opacity: ((progress - 0.5) * 2).clamp(0.0, 1.0),
                child: Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      topInset,
                      16,
                      4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _greeting,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: foreground,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        syncButton(),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CONTROLS BAR - SEARCH AND FILTER
// ============================================================

class _ControlsBar extends StatelessWidget {
  const _ControlsBar({
    required this.mode,
    required this.onModeChanged,
    required this.searchController,
    required this.filter,
    required this.onFilterChanged,
    required this.hasMoodle,
    required this.hasQuizzes,
    required this.hasManual,
  });

  final _DashboardMode mode;
  final ValueChanged<_DashboardMode> onModeChanged;

  final TextEditingController searchController;

  final _TaskFilter filter;
  final ValueChanged<_TaskFilter> onFilterChanged;

  final bool hasMoodle;
  final bool hasQuizzes;
  final bool hasManual;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final filterItems = <(_TaskFilter, String, IconData?)>[
      (_TaskFilter.all, 'Semua', null),
      (_TaskFilter.urgent, 'Mendesak', Icons.bolt_rounded),
      if (hasMoodle)
        (
          _TaskFilter.moodle,
          'Moodle',
          Icons.cloud_download_outlined,
        ),
      if (hasManual)
        (
          _TaskFilter.manual,
          'Lainnya',
          Icons.edit_outlined,
        ),
      if (hasQuizzes)
        (
          _TaskFilter.quiz,
          'Kuis',
          Icons.quiz_outlined,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SegmentedButton<_DashboardMode>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.standard,
              padding: const EdgeInsets.symmetric(vertical: 11),
              selectedBackgroundColor: scheme.primary,
              selectedForegroundColor: scheme.onPrimary,
              foregroundColor: scheme.onSurfaceVariant,
              backgroundColor: scheme.surface,
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.55),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            segments: const [
              ButtonSegment(
                value: _DashboardMode.list,
                icon: Icon(
                  Icons.view_agenda_outlined,
                  size: 18,
                ),
                label: Text('Daftar'),
              ),
              ButtonSegment(
                value: _DashboardMode.schedule,
                icon: Icon(
                  Icons.calendar_month_outlined,
                  size: 18,
                ),
                label: Text('Jadwal'),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (selection) {
              onModeChanged(selection.first);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: TextField(
            controller: searchController,
            textInputAction: TextInputAction.search,
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Cari judul, matkul, atau catatan...',
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 21,
              ),
              suffixIcon: searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Bersihkan pencarian',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: searchController.clear,
                    ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 15,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: scheme.outlineVariant,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: BorderSide(
                  color: scheme.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        if (filterItems.length > 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FilterPillBar<_TaskFilter>(
              items: filterItems,
              selected: filter,
              onSelected: onFilterChanged,
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Divider(
            height: 1,
            thickness: 0.7,
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ============================================================
// MANUAL ORDER BANNER
// ============================================================

class _ManualOrderBanner extends StatelessWidget {
  const _ManualOrderBanner({
    required this.onReset,
  });

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: scheme.primary.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.drag_indicator_rounded,
              size: 20,
              color: scheme.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Urutan diatur manual. Tugas baru diselipkan sesuai tenggat.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(width: 4),
            TextButton(
              onPressed: onReset,
              style: TextButton.styleFrom(
                foregroundColor: scheme.primary,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Otomatis'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ALL CLEAR
// ============================================================

class _AllClear extends StatelessWidget {
  const _AllClear();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: scheme.primaryContainer.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: scheme.primary.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.celebration_outlined,
                color: scheme.primary,
                size: 23,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Semua tugas beres. Waktunya istirahat sebentar.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
