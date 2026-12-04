
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/due_format.dart';
import '../../core/widgets/common.dart';
import '../../domain/models/group.dart';
import '../../providers.dart';
import 'group_detail_screen.dart';

class GroupBoardScreen extends ConsumerWidget {
  const GroupBoardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(groupsProvider);
    final groups = groupsAsync.valueOrNull;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          maxWidth: 960,
          child: groups == null
              ? (groupsAsync.hasError
                  ? ErrorState(
                      title: 'Kelompok gagal dimuat',
                      error: groupsAsync.error!,
                      onRetry: () => ref.invalidate(groupsProvider),
                    )
                  : const Center(child: CircularProgressIndicator()))
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 680 ? 2 : 1;

                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: _Header(
                            onJoin: () => showJoinGroupSheet(context),
                            onCreate: () => _create(context, ref),
                          ),
                        ),
                        if (groups.isEmpty)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: EmptyState(
                                icon: Icons.groups_outlined,
                                title: 'Belum ada kelompok',
                                message: 'Buat atau gabung ke kelompok untuk mulai.',
                              ),
                            ),
                          )
                        else ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Kelompok saya',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${groups.length}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onPrimaryContainer,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (columns == 1)
                            SliverList.builder(
                              itemCount: groups.length,
                              itemBuilder: (context, i) =>
                                  _GroupCard(group: groups[i]),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 104),
                              sliver: SliverGrid.builder(
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 132,
                                ),
                                itemCount: groups.length,
                                itemBuilder: (context, i) =>
                                    _GroupCard(group: groups[i], inGrid: true),
                              ),
                            ),
                          if (columns == 1)
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 104),
                            ),
                        ],
                      ],
                    );
                  },
                ),
        ),
      ),
      floatingActionButton: null,
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final group = await showModalBottomSheet<TaskGroup>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _CreateGroupSheet(),
    );

    if (group == null || !context.mounted) return;

    await Navigator.of(context).push(GroupDetailScreen.route(group.id));
  }
}

Future<void> showJoinGroupSheet(BuildContext context) async {
  final group = await showModalBottomSheet<TaskGroup>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _JoinGroupSheet(),
  );

  if (group == null || !context.mounted) return;

  showAppSnack(context, 'Bergabung ke ${group.name}');
  await Navigator.of(context).push(GroupDetailScreen.route(group.id));
}

class _Header extends StatelessWidget {
  const _Header({
    required this.onJoin,
    required this.onCreate,
  });

  final VoidCallback onJoin;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kelompok',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              Icon(
                Icons.groups_outlined,
                size: 28,
                color: scheme.primary,
              ),
            ],
          ),
          const SizedBox(height: 28),
          LayoutBuilder(
            builder: (context, constraints) {
              final create = FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text('Buat kelompok'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              );
              final join = OutlinedButton.icon(
                onPressed: onJoin,
                icon: const Icon(Icons.login_rounded, size: 18),
                label: const Text('Gabung'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              );

              if (constraints.maxWidth < 340) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    create,
                    const SizedBox(height: 8),
                    join,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: create),
                  const SizedBox(width: 10),
                  Expanded(child: join),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GroupCard extends ConsumerWidget {
  const _GroupCard({
    required this.group,
    this.inGrid = false,
  });

  final TaskGroup group;
  final bool inGrid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final tasks =
        ref.watch(groupTasksProvider(group.id)).valueOrNull ?? const [];
    final members =
        ref.watch(groupMembersProvider(group.id)).valueOrNull ?? const [];

    final done = tasks.where((t) => t.isCompleted).length;
    final progress = tasks.isEmpty ? 0.0 : done / tasks.length;

    final upcoming = tasks
        .where((t) => !t.isCompleted && t.dueAt != null)
        .toList()
      ..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));

    final String subtitle;
    if (tasks.isEmpty) {
      subtitle = 'Belum ada tugas';
    } else if (done == tasks.length) {
      subtitle = 'Semua tugas selesai';
    } else {
      subtitle = '$done dari ${tasks.length} tugas selesai';
    }

    return Padding(
      padding: inGrid
          ? EdgeInsets.zero
          : const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () =>
              Navigator.of(context).push(GroupDetailScreen.route(group.id)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        group.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              backgroundColor:
                                  scheme.surfaceContainerHighest,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      '${(progress * 100).round()}%',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (upcoming.isNotEmpty && !inGrid) ...[
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Berikutnya: ${upcoming.first.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DueFormat.countdown(upcoming.first.dueAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
                if (members.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.people_outline_rounded,
                        size: 17,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${members.length} anggota',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      AvatarStack(
                        names: [for (final m in members) m.displayName],
                        max: 4,
                      ),
                    ],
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

class _CreateGroupSheet extends ConsumerStatefulWidget {
  const _CreateGroupSheet();

  @override
  ConsumerState<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends ConsumerState<_CreateGroupSheet> {
  final _name = TextEditingController();
  final _you = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));

    final prefill = ref.read(savedDisplayNameProvider).valueOrNull ?? '';
    if (prefill.isNotEmpty) _you.text = prefill;
  }

  @override
  void dispose() {
    _name.dispose();
    _you.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().isEmpty || _saving) return;

    setState(() => _saving = true);

    try {
      final group = await ref.read(groupsProvider.notifier).createGroup(
            name: _name.text,
            creatorName: _you.text,
          );

      if (mounted) Navigator.pop(context, group);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SheetBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHeader(title: 'Buat kelompok'),
          const SizedBox(height: 4),
          Text(
            'Nama kelompok',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Contoh: Kelompok 3 PPL',
              prefixIcon: Icon(Icons.groups_outlined),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Nama kamu',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _you,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              hintText: 'Nama anggota',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _name.text.trim().isEmpty || _saving ? null : _submit,
            child: Text(_saving ? 'Membuat…' : 'Buat kelompok'),
          ),
        ],
      ),
    );
  }
}

class _JoinGroupSheet extends ConsumerStatefulWidget {
  const _JoinGroupSheet();

  @override
  ConsumerState<_JoinGroupSheet> createState() => _JoinGroupSheetState();
}

class _JoinGroupSheetState extends ConsumerState<_JoinGroupSheet> {
  final _code = TextEditingController();
  final _you = TextEditingController();

  String? _codeError;
  String? _groupName;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _code.addListener(_validate);

    final prefill = ref.read(savedDisplayNameProvider).valueOrNull ?? '';
    if (prefill.isNotEmpty) _you.text = prefill;
  }

  @override
  void dispose() {
    _code.dispose();
    _you.dispose();
    super.dispose();
  }

  void _validate() {
    final raw = _code.text.trim();

    String? error;
    String? name;

    if (raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;

        if (decoded['id'] is! String ||
            decoded['name'] is! String ||
            decoded['key'] is! String) {
          throw const FormatException();
        }

        name = decoded['name'] as String;
      } catch (_) {
        error = 'Kode undangan tidak valid. Coba salin ulang.';
      }
    }

    setState(() {
      _codeError = error;
      _groupName = name;
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;

    if (text == null || text.isEmpty) {
      if (mounted) showAppSnack(context, 'Papan klip kosong.');
      return;
    }

    _code.text = text.trim();
  }

  Future<void> _submit() async {
    if (_groupName == null || _saving) return;

    setState(() => _saving = true);

    try {
      final payload = _code.text.trim();

      await ref.read(groupsProvider.notifier).joinGroupFromInvite(
            invitePayload: payload,
            memberName: _you.text,
          );

      final id =
          (jsonDecode(payload) as Map<String, dynamic>)['id'] as String;

      final groups = await ref.read(groupsProvider.future);
      final group = groups.where((g) => g.id == id).firstOrNull;

      if (mounted) Navigator.pop(context, group);
    } catch (e) {
      if (!mounted) return;

      setState(() => _saving = false);
      showAppSnack(context, 'Gagal bergabung. ${friendlyError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SheetBody(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHeader(title: 'Gabung kelompok'),
          const SizedBox(height: 4),
          Text(
            'Kode undangan',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _code,
            minLines: 2,
            maxLines: 3,
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
            ),
            decoration: InputDecoration(
              hintText: 'Tempel kode undangan',
              errorText: _codeError,
              errorMaxLines: 2,
              suffixIcon: IconButton(
                tooltip: 'Tempel kode',
                icon: const Icon(Icons.content_paste_rounded),
                onPressed: _paste,
              ),
            ),
          ),
          if (_groupName != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 19,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Kelompok: $_groupName',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Nama kamu',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _you,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              hintText: 'Nama anggota',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _groupName == null || _saving ? null : _submit,
            child: Text(_saving ? 'Bergabung…' : 'Gabung kelompok'),
          ),
        ],
      ),
    );
  }
}
