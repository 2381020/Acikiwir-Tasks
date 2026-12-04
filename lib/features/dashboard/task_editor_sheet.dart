
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/common.dart';
import '../../core/widgets/deadline_picker.dart';
import '../../domain/models/personal_task.dart';
import '../../providers.dart';
import '../tasks/moodle_task_sheet.dart';

/// Quick-add and edit sheet.
/// Designed for fast task capture with minimal UI.
class TaskEditorSheet extends ConsumerStatefulWidget {
  const TaskEditorSheet({
    super.key,
    this.task,
    this.initialCourse = '',
    this.initialDueAt,
    required this.messenger,
  });

  final PersonalTask? task;
  final String initialCourse;
  final DateTime? initialDueAt;
  final ScaffoldMessengerState messenger;

  /// Opens the editor for a new or manual task.
  /// Moodle tasks use their own read-only detail sheet.
  static Future<void> show(
    BuildContext context, {
    PersonalTask? task,
    String initialCourse = '',
    DateTime? initialDueAt,
  }) {
    if (task != null && task.isMoodle) {
      return MoodleTaskSheet.show(context, task);
    }

    final messenger = ScaffoldMessenger.of(context);

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TaskEditorSheet(
        task: task,
        initialCourse: initialCourse,
        initialDueAt: initialDueAt,
        messenger: messenger,
      ),
    );
  }

  @override
  ConsumerState<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<TaskEditorSheet> {
  late final TextEditingController _title;
  late final TextEditingController _course;
  late final TextEditingController _notes;

  DateTime? _due;
  bool _saving = false;
  bool _showNotes = false;
  bool _titleHasText = false;

  bool get _editing => widget.task != null;

  @override
  void initState() {
    super.initState();

    final task = widget.task;

    _title = TextEditingController(text: task?.title ?? '')
      ..addListener(_onTitleChanged);
    _titleHasText = _title.text.trim().isNotEmpty;

    _course = TextEditingController(
      text: task?.course ?? widget.initialCourse,
    )..addListener(_refresh);

    _notes = TextEditingController(
      text: task?.notes ?? '',
    );

    _showNotes = (task?.notes ?? '').isNotEmpty;

    _due = task != null
        ? task.dueAt
        : (widget.initialDueAt ?? DeadlinePicker.defaultDue());
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  /// Title only decides whether the save button is enabled, so avoid
  /// rebuilding the whole sheet (deadline picker included) on every
  /// keystroke.
  void _onTitleChanged() {
    final hasText = _title.text.trim().isNotEmpty;
    if (hasText == _titleHasText) return;
    if (mounted) setState(() => _titleHasText = hasText);
  }

  @override
  void dispose() {
    _title.dispose();
    _course.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Active courses, sorted by most recently used.
  List<String> _courseChoices() {
    final courses = ref.watch(coursesProvider).valueOrNull ?? const [];
    final tasks = ref.read(personalTasksProvider).valueOrNull ?? const [];

    final lastUsed = <String, DateTime>{};

    for (final task in tasks) {
      final id = task.courseId;
      if (id == null) continue;

      final previous = lastUsed[id];

      if (previous == null || task.updatedAt.isAfter(previous)) {
        lastUsed[id] = task.updatedAt;
      }
    }

    final active = courses.where((course) => course.isActive).toList()
      ..sort((a, b) {
        final aUsed = lastUsed[a.id];
        final bUsed = lastUsed[b.id];

        if (aUsed != null && bUsed != null) {
          return bUsed.compareTo(aUsed);
        }

        if (aUsed != null) return -1;
        if (bUsed != null) return 1;

        return a.name.toLowerCase().compareTo(
              b.name.toLowerCase(),
            );
      });

    return [
      for (final course in active.take(10)) course.name,
    ];
  }

  Future<void> _save() async {
    final title = _title.text.trim();

    if (title.isEmpty || _saving) return;

    setState(() => _saving = true);

    final notifier = ref.read(personalTasksProvider.notifier);

    try {
      if (_editing) {
        await notifier.updateTask(
          widget.task!,
          title: title,
          course: _course.text,
          notes: _notes.text,
          dueAt: _due,
        );
      } else {
        await notifier.addTask(
          title: title,
          course: _course.text,
          notes: _notes.text,
          dueAt: _due,
        );
      }

      if (!mounted) return;

      Navigator.pop(context);

      widget.messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _editing ? 'Perubahan disimpan' : 'Tugas dicatat',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;

      setState(() => _saving = false);

      widget.messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan. ${friendlyError(e)}'),
        ),
      );
    }
  }

  Future<void> _delete() async {
    final task = widget.task!;
    final notifier = ref.read(personalTasksProvider.notifier);

    Navigator.pop(context);

    await notifier.deleteTask(task);

    widget.messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Tugas dihapus'),
          action: SnackBarAction(
            label: 'Urungkan',
            onPressed: () => notifier.restoreTask(task),
          ),
        ),
      );
  }

  void _selectCourse(String course) {
    _course.text = course;
    _course.selection = TextSelection.collapsed(
      offset: course.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final courses = _courseChoices()
        .where(
          (course) =>
              course.toLowerCase() != _course.text.trim().toLowerCase(),
        )
        .toList();

    return SheetBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          SheetHeader(
            title: _editing ? 'Ubah tugas' : 'Tugas baru',
            trailing: _editing
                ? IconButton(
                    tooltip: 'Hapus tugas',
                    onPressed: _delete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: scheme.error,
                    ),
                  )
                : null,
          ),

          // Task title
          TextField(
            controller: _title,
            autofocus: !_editing,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
            decoration: const InputDecoration(
              labelText: 'Judul tugas',
              hintText: 'Mau ngerjain apa?',
            ),
          ),

          const SizedBox(height: 12),

          // Course
          TextField(
            controller: _course,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Mata kuliah',
              hintText: 'Mata kuliah (opsional)',
              prefixIcon: const Icon(Icons.school_outlined),
              suffixIcon: _course.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus matkul',
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                      ),
                      onPressed: () => _course.clear(),
                    ),
            ),
          ),

          // Course suggestions
          if (courses.isNotEmpty) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < courses.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    ActionChip(
                      label: Text(courses[i]),
                      onPressed: () => _selectCourse(courses[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Optional notes
          if (!_showNotes)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  setState(() => _showNotes = true);
                },
                icon: const Icon(
                  Icons.sticky_note_2_outlined,
                  size: 18,
                ),
                label: const Text('Tambah catatan'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                ),
              ),
            )
          else
            TextField(
              controller: _notes,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan',
                hintText: 'Catatan pribadi (opsional)',
                prefixIcon: Icon(
                  Icons.sticky_note_2_outlined,
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Deadline
          Text(
            'Tenggat',
            style: theme.textTheme.labelLarge,
          ),

          const SizedBox(height: 10),

          DeadlinePicker(
            value: _due,
            onChanged: (value) {
              setState(() => _due = value);
            },
          ),

          const SizedBox(height: 20),

          // Save button
          FilledButton(
            onPressed: !_titleHasText || _saving
                ? null
                : _save,
            child: Text(
              _saving
                  ? 'Menyimpan…'
                  : _editing
                      ? 'Simpan perubahan'
                      : 'Simpan',
            ),
          ),
        ],
      ),
    );
  }
}
