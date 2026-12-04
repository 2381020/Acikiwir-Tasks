
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/due_format.dart';
import '../../core/widgets/common.dart';
import '../../providers.dart';
import '../courses/courses_screen.dart';
import '../courses/moodle_login_sheet.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _lockEnabled = false;
  bool _togglingLock = false;

  @override
  void initState() {
    super.initState();
    _loadLockPreference();
  }

  Future<void> _loadLockPreference() async {
    bool enabled;

    try {
      enabled = await ref
          .read(appLockServiceProvider)
          .isAppLockEnabled();
    } catch (_) {
      enabled = false;
    }

    if (mounted) {
      setState(() => _lockEnabled = enabled);
    }
  }

  Future<void> _toggleAppLock(bool nextValue) async {
    if (_togglingLock) return;

    setState(() => _togglingLock = true);

    try {
      final lockService = ref.read(appLockServiceProvider);

      final supported =
          await lockService.canCheckBiometricsOrDeviceCredential();

      if (nextValue) {
        if (!supported) {
          if (mounted) {
            showAppSnack(
              context,
              'HP ini belum punya PIN, pola, atau sidik jari. '
              'Atur kunci layar di pengaturan Android dulu.',
            );
          }
          return;
        }

        final verified = await lockService.authenticateNow(
          reason: 'Verifikasi untuk mengaktifkan kunci aplikasi',
        );

        if (!verified) {
          if (mounted) {
            showAppSnack(
              context,
              'Verifikasi dibatalkan. Kunci aplikasi belum aktif.',
            );
          }
          return;
        }
      } else if (supported) {
        final verified = await lockService.authenticateNow(
          reason: 'Verifikasi untuk menonaktifkan kunci aplikasi',
        );

        if (!verified) return;
      }

      await lockService.setAppLockEnabled(nextValue);

      if (mounted) {
        setState(() => _lockEnabled = nextValue);
      }
    } catch (err) {
      if (mounted) {
        showAppSnack(
          context,
          'Gagal mengubah kunci aplikasi. ${friendlyError(err)}',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _togglingLock = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          maxWidth: 760,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              // HEADER
              Padding(
                padding: const EdgeInsets.only(
                  left: 14,
                  right: 4,
                  bottom: 24,
                ),
                child: Text(
                  'Pengaturan',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: scheme.onSurface,
                  ),
                ),
              ),

              // MOODLE
              const SectionLabel('Moodle'),
              const _Group(
                children: [
                  _MoodleAccountTile(),
                ],
              ),

              // APPEARANCE
              const SectionLabel('Tampilan'),
              _Group(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.palette_outlined,
                              color: scheme.onSurfaceVariant,
                              size: 21,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Tema aplikasi',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const _ThemeSegmentedControl(),
                      ],
                    ),
                  ),
                ],
              ),

              // REMINDERS AND SECURITY
              const SectionLabel('Pengingat & keamanan'),
              _Group(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Icon(
                      Icons.notifications_active_outlined,
                      color: scheme.onSurfaceVariant,
                    ),
                    title: const Text('Pengingat tenggat'),
                    subtitle: const Text(
                      'Notifikasi otomatis pada H-3 dan H-1.',
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        final ok = await ref
                            .read(reminderServiceProvider)
                            .initialize();

                        if (!context.mounted) return;

                        showAppSnack(
                          context,
                          ok
                              ? 'Notifikasi lokal aktif untuk pengingat H-3 dan H-1.'
                              : 'Notifikasi tidak tersedia di perangkat ini.',
                        );
                      },
                      child: const Text('Periksa'),
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                    ),
                    secondary: Icon(
                      Icons.fingerprint_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                    title: const Text('Kunci aplikasi'),
                    subtitle: const Text(
                      'Gunakan PIN, pola, atau sidik jari.',
                    ),
                    value: _lockEnabled,
                    onChanged: _togglingLock ? null : _toggleAppLock,
                  ),
                ],
              ),

              // DATA AND PRIVACY
              const SectionLabel('Data & privasi'),
              _Group(
                children: [
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Icon(
                      Icons.phone_android_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                    title: const Text('Penyimpanan lokal'),
                    subtitle: const Text(
                      'Tugas pribadi tersimpan di perangkat ini.',
                    ),
                  ),
                  Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Icon(
                      Icons.delete_forever_outlined,
                      color: scheme.error,
                    ),
                    title: Text(
                      'Hapus semua data',
                      style: TextStyle(
                        color: scheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: const Text(
                      'Hapus tugas, kelompok, pengingat, dan akun Moodle.',
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: scheme.onSurfaceVariant,
                    ),
                    onTap: () => _confirmWipeAllData(context),
                  ),
                ],
              ),

              // APP VERSION
              const SizedBox(height: 32),
              Center(
                child: Column(
                  children: [
                    Text(
                      'Acikiwir Tasks',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Versi 0.1.1',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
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

  Future<void> _confirmWipeAllData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.delete_forever_outlined,
          color: Theme.of(ctx).colorScheme.error,
        ),
        title: const Text('Hapus semua data?'),
        content: const Text(
          'Semua tugas pribadi, kelompok, pengingat, dan akun Moodle '
          'di HP ini akan dihapus permanen. Anggota kelompok akan '
          'diberi tahu saat sinkron berikutnya.',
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
            child: const Text('Hapus permanen'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await ref
        .read(groupsProvider.notifier)
        .sendWipeTombstonesBestEffort();

    await ref
        .read(licenseClientProvider)
        .revokeCurrentDeviceBestEffort();

    try {
      await ref.read(reminderServiceProvider).cancelAll();
    } catch (_) {
      // Best-effort notification cancellation.
    }

    try {
      await ref.read(moodleAccountStoreProvider).clear();
    } catch (_) {
      // Best-effort token removal.
    }

    await clearMoodleWebSession();

    await ref.read(databaseHelperProvider).wipeAllData();

    ref.invalidate(personalTasksProvider);
    ref.invalidate(coursesProvider);
    ref.invalidate(moodleAccountProvider);
    ref.invalidate(groupsProvider);
    ref.invalidate(allGroupTasksProvider);
    ref.invalidate(activeDaysProvider);
    ref.invalidate(themeModeProvider);
    ref.invalidate(savedDisplayNameProvider);

    if (mounted) {
      setState(() => _lockEnabled = false);

      showAppSnack(
        this.context,
        'Seluruh data di HP ini sudah dihapus.',
      );
    }
  }
}

// ============================================================
// MOODLE ACCOUNT
// ============================================================

class _MoodleAccountTile extends ConsumerWidget {
  const _MoodleAccountTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final account = ref.watch(moodleAccountProvider).valueOrNull;
    final syncing = ref.watch(moodleSyncingProvider);

    if (account == null) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 4,
        ),
        leading: Icon(
          Icons.cloud_download_outlined,
          color: scheme.onSurfaceVariant,
        ),
        title: const Text('Hubungkan Moodle UNAI'),
        subtitle: const Text(
          'Ambil mata kuliah dan tugas secara otomatis.',
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: scheme.onSurfaceVariant,
        ),
        onTap: () => showMoodleLoginSheet(context),
      );
    }

    final last = account.lastSyncAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: const EdgeInsets.fromLTRB(
            16,
            8,
            16,
            4,
          ),
          leading: Avatar(
            account.fullName,
            size: 42,
          ),
          title: Text(
            account.fullName.isEmpty
                ? account.username
                : account.fullName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              '${account.username} · '
              '${syncing
                  ? 'menyinkronkan…'
                  : last == null
                      ? 'belum sinkron'
                      : 'sinkron ${DueFormat.ago(last)}'}',
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            16,
            8,
            16,
            14,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: syncing
                      ? null
                      : () => syncMoodleWithFeedback(context, ref),
                  icon: const Icon(Icons.sync_rounded),
                  label: const Text('Sinkronkan'),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => _confirmDisconnect(context, ref),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                child: const Text('Putuskan'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDisconnect(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Putuskan Moodle?'),
        content: const Text(
          'Token akses dihapus dari HP ini. Matkul dan tugas yang '
          'sudah diambil tetap tersimpan, tapi tidak diperbarui lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Putuskan'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await ref.read(moodleAccountProvider.notifier).disconnect();
    }
  }
}

// ============================================================
// SETTINGS GROUP
// ============================================================

class _Group extends StatelessWidget {
  const _Group({
    required this.children,
  });

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

// ============================================================
// THEME CONTROL
// ============================================================

class _ThemeSegmentedControl extends ConsumerWidget {
  const _ThemeSegmentedControl();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final themeMode =
        ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.system;

    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<ThemeMode>(
        showSelectedIcon: false,
        expandedInsets: EdgeInsets.zero,
        style: SegmentedButton.styleFrom(
          visualDensity: VisualDensity.standard,
          padding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 12,
          ),
          minimumSize: const Size(0, 48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          selectedBackgroundColor: scheme.primary,
          selectedForegroundColor: scheme.onPrimary,
          foregroundColor: scheme.onSurfaceVariant,
          backgroundColor: scheme.surface,
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.65),
          ),
          textStyle: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        segments: const [
          ButtonSegment(
            value: ThemeMode.system,
            icon: Icon(
              Icons.brightness_auto_outlined,
              size: 17,
            ),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Sistem',
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ),
          ButtonSegment(
            value: ThemeMode.light,
            icon: Icon(
              Icons.light_mode_outlined,
              size: 17,
            ),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Terang',
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ),
          ButtonSegment(
            value: ThemeMode.dark,
            icon: Icon(
              Icons.dark_mode_outlined,
              size: 17,
            ),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Gelap',
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ),
        ],
        selected: {themeMode},
        onSelectionChanged: (selection) {
          ref.read(themeModeProvider.notifier).setMode(selection.first);
        },
      ),
    );
  }
}
