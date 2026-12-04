
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/format/due_format.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/deadline_picker.dart';
import '../../domain/models/group.dart';
import '../../providers.dart';

/// One group's board: progress, members and shared tasks.
class GroupDetailScreen extends ConsumerStatefulWidget {
  const GroupDetailScreen({
    super.key,
    required this.groupId,
  });

  final String groupId;

  static Route<void> route(String groupId) => MaterialPageRoute(
        builder: (_) => GroupDetailScreen(groupId: groupId),
      );

  @override
  ConsumerState<GroupDetailScreen> createState() =>
      _GroupDetailScreenState();
}

class _GroupDetailScreenState
    extends ConsumerState<GroupDetailScreen> {
  bool _showDone = false;
  String _memberFilter = '__all__';

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(groupsProvider);
    final groups = groupsAsync.valueOrNull;

    if (groups == null) {
      return Scaffold(
        appBar: AppBar(),
        body: groupsAsync.hasError
            ? ErrorState(
                title: 'Kelompok gagal dimuat',
                error: groupsAsync.error!,
                onRetry: () => ref.invalidate(groupsProvider),
              )
            : const Center(
                child: CircularProgressIndicator(),
              ),
      );
    }

    final group = groups
        .where((g) => g.id == widget.groupId)
        .firstOrNull;

    if (group == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.groups_outlined,
          title: 'Kelompok tidak ditemukan',
          message:
              'Kamu sudah keluar dari kelompok ini atau kelompok telah dihapus.',
          actions: [
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kembali'),
            ),
          ],
        ),
      );
    }

    final tasksAsync = ref.watch(
      groupTasksProvider(widget.groupId),
    );

    final members = ref
            .watch(groupMembersProvider(widget.groupId))
            .valueOrNull ??
        const [];

    final names = {
      for (final member in members)
        member.memberId: member.displayName,
    };

    final tasks = tasksAsync.valueOrNull;

    // Filter tasks by selected member.
    final filtered = tasks?.where((task) {
      if (_memberFilter == '__all__') return true;

      if (_memberFilter == '__unassigned__') {
        return task.assigneeId.isEmpty;
      }

      return task.assigneeId == _memberFilter;
    }).toList();

    // Sort unfinished tasks by deadline.
    final open = [
      ...?filtered?.where((task) => !task.isCompleted),
    ]..sort((a, b) {
        if (a.dueAt == null && b.dueAt == null) {
          return a.title.compareTo(b.title);
        }

        if (a.dueAt == null) return 1;
        if (b.dueAt == null) return -1;

        return a.dueAt!.compareTo(b.dueAt!);
      });

    // Sort completed tasks by completion date.
    final done = [
      ...?filtered?.where((task) => task.isCompleted),
    ]..sort(
        (a, b) => (b.completedAt ?? DateTime(0))
            .compareTo(a.completedAt ?? DateTime(0)),
      );

    void toggle(GroupTask task) {
      ref
          .read(groupsProvider.notifier)
          .toggleGroupTask(group, task);
    }

    final memberFilters = <(String, String, IconData?)>[
      ('__all__', 'Semua', null),
      if (tasks != null &&
          tasks.any((task) => task.assigneeId.isEmpty))
        (
          '__unassigned__',
          'Belum ada PJ',
          Icons.person_off_outlined,
        ),
      for (final member in members)
        (member.memberId, member.displayName, null),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          group.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Undang anggota',
            icon: const Icon(Icons.person_add_alt_rounded),
            onPressed: () => _showInvite(context, group),
          ),
          PopupMenuButton<String>(
            tooltip: 'Lainnya',
            onSelected: (value) {
              switch (value) {
                case 'rename':
                  _showRenameDialog(context, group);
                case 'leave':
                  _confirmLeave(context, group);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Ubah nama kelompok'),
                ),
              ),
              PopupMenuItem(
                value: 'leave',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.logout_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    'Keluar dari kelompok',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),

      body: ResponsiveCenter(
        maxWidth: 920,
        child: tasks == null
            ? tasksAsync.hasError
                ? ErrorState(
                    title: 'Tugas kelompok gagal dimuat',
                    error: tasksAsync.error!,
                    onRetry: () => ref.invalidate(
                      groupTasksProvider(widget.groupId),
                    ),
                  )
                : const Center(
                    child: CircularProgressIndicator(),
                  )
            : ListView(
                padding: const EdgeInsets.only(bottom: 104),
                children: [
                  // Group progress summary.
                  _SummaryCard(
                    total: tasks.length,
                    done: tasks
                        .where((task) => task.isCompleted)
                        .length,
                    memberCount: members.length,
                  ),

                  // Member filter.
                  if (tasks.isNotEmpty &&
                      memberFilters.length > 2) ...[
                    const SizedBox(height: 12),
                    FilterPillBar<String>(
                      items: memberFilters,
                      selected: _memberFilter,
                      onSelected: (value) {
                        setState(() {
                          _memberFilter = value;
                        });
                      },
                    ),
                  ],

                  // Empty group.
                  if (tasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: EmptyState(
                        icon: Icons.assignment_outlined,
                        title: 'Belum ada tugas kelompok',
                        message:
                            'Tambahkan tugas dan tentukan penanggung jawabnya.',
                        actions: [
                          FilledButton.icon(
                            onPressed: () => _editTask(
                              context,
                              group,
                            ),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Tambah tugas'),
                          ),
                        ],
                      ),
                    )

                  // No matching tasks.
                  else if (open.isEmpty && done.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: EmptyState(
                        icon: Icons.filter_list_off_rounded,
                        title: 'Tidak ada tugas',
                        message:
                            'Belum ada tugas untuk anggota yang dipilih.',
                        actions: [
                          FilledButton.tonal(
                            onPressed: () {
                              setState(() {
                                _memberFilter = '__all__';
                              });
                            },
                            child: const Text('Tampilkan semua'),
                          ),
                        ],
                      ),
                    ),

                  // Unfinished tasks.
                  if (open.isNotEmpty) ...[
                    SectionLabel(
                      'Belum selesai',
                      count: open.length,
                    ),
                    for (final task in open)
                      _GroupTaskTile(
                        key: ValueKey(task.id),
                        task: task,
                        assigneeName: _assigneeName(
                          task,
                          names,
                        ),
                        onToggle: () => toggle(task),
                        onOpen: () => _editTask(
                          context,
                          group,
                          task: task,
                        ),
                        onDelete: () => _deleteTask(
                          context,
                          group,
                          task,
                        ),
                      ),
                  ],

                  // Completed tasks.
                  if (done.isNotEmpty) ...[
                    SectionLabel(
                      'Selesai',
                      count: done.length,
                      expanded: _showDone,
                      onToggle: () {
                        setState(() {
                          _showDone = !_showDone;
                        });
                      },
                    ),
                    AnimatedCollapsible(
                      expanded: _showDone,
                      animate: done.length <= 8,
                      child: Column(
                        children: [
                          for (final task in done)
                            _GroupTaskTile(
                              key: ValueKey(task.id),
                              task: task,
                              assigneeName: _assigneeName(
                                task,
                                names,
                              ),
                              onToggle: () => toggle(task),
                              onOpen: () => _editTask(
                                context,
                                group,
                                task: task,
                              ),
                              onDelete: () => _deleteTask(
                                context,
                                group,
                                task,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
      ),

      // No FAB: adding a task is available through the empty state.
      floatingActionButton: null,
    );
  }

  /// PJ is stored as a member ID.
  /// Older tasks may contain a typed name.
  static String? _assigneeName(
    GroupTask task,
    Map<String, String> names,
  ) {
    if (task.assigneeId.isEmpty) return null;

    return names[task.assigneeId] ?? task.assigneeId;
  }

  void _editTask(
    BuildContext context,
    TaskGroup group, {
    GroupTask? task,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _GroupTaskEditorSheet(
        group: group,
        task: task,
      ),
    );
  }

  Future<bool> _confirmDeleteTask(
    BuildContext context,
    GroupTask task,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus tugas kelompok?'),
        content: Text(
          'Tugas "${task.title}" akan dihapus untuk semua anggota kelompok.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    return ok == true;
  }

  Future<void> _deleteTask(
    BuildContext context,
    TaskGroup group,
    GroupTask task,
  ) async {
    await ref
        .read(groupsProvider.notifier)
        .deleteGroupTask(group, task);

    if (context.mounted) {
      showAppSnack(
        context,
        'Tugas "${task.title}" dihapus.',
      );
    }
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    TaskGroup group,
  ) async {
    final controller = TextEditingController(
      text: group.name,
    );

    final next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah nama kelompok'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Nama kelompok',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              ctx,
              controller.text.trim(),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (next == null || next.isEmpty) return;

    await ref
        .read(groupsProvider.notifier)
        .renameGroup(group, next);
  }

  Future<void> _confirmLeave(
    BuildContext context,
    TaskGroup group,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Keluar dari ${group.name}?'),
        content: const Text(
          'Kelompok ini akan dihapus dari HP ini dan anggota lain '
          'akan diberi tahu saat sinkron berikutnya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    Navigator.of(this.context).pop();

    await ref
        .read(groupsProvider.notifier)
        .leaveOrDeleteGroup(group);
  }

  // Invite group members using a QR code.
  void _showInvite(
    BuildContext context,
    TaskGroup group,
  ) {
    final payload = group.toInvitePayload();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final scheme = theme.colorScheme;

        return SheetBody(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetHeader(
                title: 'Undang anggota',
                subtitle:
                    'Bagikan kode ini kepada teman yang ingin bergabung '
                    'ke kelompok ${group.name}.',
              ),

              Center(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: scheme.outlineVariant,
                    ),
                  ),
                  child: QrImageView(
                    data: payload,
                    size: 190,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Color(0xFF2C2C2A),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Color(0xFF2C2C2A),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Kode undangan memberikan akses untuk bergabung '
                'ke kelompok. Bagikan hanya kepada anggota yang kamu percaya.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 20),

              FilledButton.icon(
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: payload),
                  );

                  Navigator.pop(ctx);

                  showAppSnack(
                    context,
                    'Kode undangan disalin',
                  );
                },
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Salin kode undangan'),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Minimal group progress summary.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.total,
    required this.done,
    required this.memberCount,
  });

  final int total;
  final int done;
  final int memberCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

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
                    const SizedBox(height: 6),
                    Text(
                      '$memberCount anggota · $total tugas',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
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

/// Shared group task item.
class _GroupTaskTile extends StatelessWidget {
  const _GroupTaskTile({
    super.key,
    required this.task,
    required this.assigneeName,
    required this.onToggle,
    required this.onOpen,
    required this.onDelete,
  });

  final GroupTask task;
  final String? assigneeName;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final urgency = DueFormat.urgencyOf(
      task.dueAt,
      done: task.isCompleted,
    );

    final style = UrgencyColors.on(context).of(urgency);

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 4,
        ),
        child: Dismissible(
        key: ValueKey('group-swipe-${task.id}'),

        // Swipe right: mark as completed or reopen.
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                task.isCompleted
                    ? Icons.undo_rounded
                    : Icons.check_rounded,
                color: scheme.onPrimary,
              ),
              const SizedBox(width: 8),
              Text(
                task.isCompleted
                    ? 'Belum selesai'
                    : 'Selesai',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onPrimary,
                ),
              ),
            ],
          ),
        ),

        // Swipe left: delete task.
        secondaryBackground: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: scheme.error,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Hapus',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onError,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.delete_outline_rounded,
                color: scheme.onError,
              ),
            ],
          ),
        ),

        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            onToggle();
            return false;
          }

          final state = context
              .findAncestorStateOfType<_GroupDetailScreenState>();

          if (state == null) return false;

          return state._confirmDeleteTask(context, task);
        },

        onDismissed: (direction) {
          if (direction == DismissDirection.endToStart) {
            onDelete();
          }
        },

        child: Card(
          child: InkWell(
            onTap: onOpen,
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: style.stripe,
                    width: 4,
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(2, 6, 14, 6),
              child: Row(
                children: [
                  CircleCheck(
                    checked: task.isCompleted,
                    onTap: onToggle,
                  ),

                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: task.isCompleted
                                  ? scheme.onSurfaceVariant
                                  : null,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: scheme.onSurfaceVariant,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment:
                                WrapCrossAlignment.center,
                            children: [
                              if (assigneeName != null)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Avatar(
                                      assigneeName!,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 6),
                                    ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(
                                        maxWidth: 140,
                                      ),
                                      child: Text(
                                        assigneeName!,
                                        maxLines: 1,
                                        overflow:
                                            TextOverflow.ellipsis,
                                        style:
                                            theme.textTheme.bodySmall,
                                      ),
                                    ),
                                  ],
                                )
                              else
                                Text(
                                  'Belum ada PJ',
                                  style:
                                      theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),

                              if (task.dueAt != null)
                                Text(
                                  '· ${DueFormat.dueText(task.dueAt!)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),

                              if (task.description.isNotEmpty)
                                Icon(
                                  Icons.sticky_note_2_outlined,
                                  size: 14,
                                  color: scheme.onSurfaceVariant,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// Add and edit shared group tasks.
class _GroupTaskEditorSheet
    extends ConsumerStatefulWidget {
  const _GroupTaskEditorSheet({
    required this.group,
    this.task,
  });

  final TaskGroup group;
  final GroupTask? task;

  @override
  ConsumerState<_GroupTaskEditorSheet> createState() =>
      _GroupTaskEditorSheetState();
}

class _GroupTaskEditorSheetState
    extends ConsumerState<_GroupTaskEditorSheet> {
  late final TextEditingController _title;
  late final TextEditingController _description;

  late String _assignee;

  DateTime? _due;
  bool _saving = false;
  bool _titleHasText = false;

  bool get _editing => widget.task != null;

  @override
  void initState() {
    super.initState();

    final task = widget.task;

    _title = TextEditingController(
      text: task?.title ?? '',
    )..addListener(_onTitleChanged);
    _titleHasText = _title.text.trim().isNotEmpty;

    _description = TextEditingController(
      text: task?.description ?? '',
    );

    _assignee = task?.assigneeId ?? '';

    _due = task != null
        ? task.dueAt
        : DeadlinePicker.defaultDue();
  }

  /// Only the save button depends on the title, so don't rebuild the whole
  /// sheet (deadline picker, assignee chips) on every keystroke.
  void _onTitleChanged() {
    final hasText = _title.text.trim().isNotEmpty;
    if (hasText == _titleHasText) return;
    if (mounted) setState(() => _titleHasText = hasText);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_title.text.trim().isEmpty || _saving) return;

    setState(() => _saving = true);

    try {
      final notifier = ref.read(groupsProvider.notifier);

      if (_editing) {
        await notifier.updateGroupTask(
          group: widget.group,
          task: widget.task!,
          title: _title.text.trim(),
          description: _description.text,
          assigneeId: _assignee,
          dueAt: _due,
          clearDueAt: _due == null,
        );
      } else {
        await notifier.addGroupTask(
          group: widget.group,
          title: _title.text.trim(),
          description: _description.text,
          assigneeId: _assignee,
          dueAt: _due,
        );
      }

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _saving = false);

      showAppSnack(
        context,
        'Gagal menyimpan. ${friendlyError(e)}',
      );
    }
  }

  Future<void> _delete() async {
    final task = widget.task!;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus tugas kelompok?'),
        content: Text(
          'Tugas "${task.title}" akan dihapus untuk semua anggota kelompok.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    Navigator.pop(context);

    await ref
        .read(groupsProvider.notifier)
        .deleteGroupTask(widget.group, task);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final members = ref
            .watch(groupMembersProvider(widget.group.id))
            .valueOrNull ??
        const [];

    return SheetBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeader(
            title: _editing
                ? 'Ubah tugas kelompok'
                : 'Tugas kelompok',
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

          // Task title.
          TextField(
            controller: _title,
            autofocus: !_editing,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
            decoration: const InputDecoration(
              labelText: 'Judul tugas',
              hintText: 'Mis. Buat slide bab 2',
            ),
          ),

          const SizedBox(height: 12),

          // Optional description.
          TextField(
            controller: _description,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Deskripsi',
              hintText: 'Catatan atau rincian tugas (opsional)',
              prefixIcon: Icon(
                Icons.sticky_note_2_outlined,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Assignee.
          Text(
            'Penanggung jawab (PJ)',
            style: theme.textTheme.labelLarge,
          ),

          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Belum ditentukan'),
                selected: _assignee.isEmpty,
                onSelected: (_) {
                  setState(() => _assignee = '');
                },
              ),
              for (final member in members)
                ChoiceChip(
                  avatar: Avatar(
                    member.displayName,
                    size: 22,
                  ),
                  label: Text(member.displayName),
                  selected: _assignee == member.memberId,
                  onSelected: (_) {
                    setState(() {
                      _assignee = member.memberId;
                    });
                  },
                ),
            ],
          ),

          const SizedBox(height: 20),

          // Deadline.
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

          const SizedBox(height: 24),

          // Save.
          FilledButton(
            onPressed: !_titleHasText || _saving
                ? null
                : _submit,
            child: Text(
              _saving
                  ? 'Menyimpan…'
                  : _editing
                      ? 'Simpan perubahan'
                      : 'Tambah & bagikan',
            ),
          ),
        ],
      ),
    );
  }
}
