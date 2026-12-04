import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/common.dart';
import 'features/courses/courses_screen.dart';
import 'features/dashboard/priority_dashboard_screen.dart';
import 'features/groups/group_board_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/dashboard/task_editor_sheet.dart';
import 'providers.dart';

class AcikiwirApp extends ConsumerWidget {
  const AcikiwirApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode =
        ref.watch(themeModeProvider).valueOrNull ?? ThemeMode.light;

    return MaterialApp(
      title: 'Acikiwir Tasks',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootMessengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const _AppRoot(),
    );
  }
}

class _AppRoot extends ConsumerStatefulWidget {
  const _AppRoot();

  @override
  ConsumerState<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends ConsumerState<_AppRoot> {
  int _tabIndex = 0;
  bool _unlocked = false;
  bool _checkingLock = true;

  /// Tabs are built lazily on first visit.
  final Set<int> _visitedTabs = {0};

  void _selectTab(int index) {
    if (index == _tabIndex) return;

    setState(() {
      _tabIndex = index;
      _visitedTabs.add(index);
    });
  }

  List<Widget> _buildScreens() {
    const screens = <Widget>[
      PriorityDashboardScreen(),
      CoursesScreen(),
      GroupBoardScreen(),
      SettingsScreen(),
    ];

    return [
      for (var i = 0; i < screens.length; i++)
        _visitedTabs.contains(i) ? screens[i] : const SizedBox.shrink(),
    ];
  }

  @override
  void initState() {
    super.initState();
    _checkDeviceLock();
  }

  Future<void> _checkDeviceLock() async {
    setState(() => _checkingLock = true);

    bool ok = false;

    try {
      final lock = ref.read(appLockServiceProvider);
      ok = await lock.authenticateIfEnabled();
    } catch (_) {
      ok = false;
    }

    if (mounted) {
      setState(() {
        _unlocked = ok;
        _checkingLock = false;
      });
    }

    if (ok) {
      ref.read(moodleAccountProvider.notifier).syncIfStale();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      child: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (_checkingLock || !_unlocked) {
      return _LockScreen(
        key: const ValueKey('lock'),
        checking: _checkingLock,
        onUnlock: _checkDeviceLock,
      );
    }

    final screens = _buildScreens();

    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= 640;

    // Periksa apakah keyboard sedang terbuka.
    final keyboardIsOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    if (useRail) {
      return Scaffold(
        key: const ValueKey('home'),
        extendBody: true,

        // FAB disembunyikan ketika keyboard terbuka.
        floatingActionButton:
            keyboardIsOpen ? null : _buildFloatingActionButton(context, ref),

        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

        body: Row(
          children: [
            _buildRailNavigation(context, ref),
            Expanded(
              child: IndexedStack(
                index: _tabIndex,
                children: screens,
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildBottomBar(context, ref),
      );
    }

    return Scaffold(
      key: const ValueKey('home'),

      // FAB disembunyikan ketika keyboard terbuka.
      floatingActionButton:
          keyboardIsOpen ? null : _buildFloatingActionButton(context, ref),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      bottomNavigationBar: _buildBottomBar(context, ref),

      body: IndexedStack(
        index: _tabIndex,
        children: screens,
      ),
    );
  }

  Widget _buildRailNavigation(BuildContext context, WidgetRef ref) {
    return NavigationRail(
      selectedIndex: _tabIndex,
      minWidth: 80,
      minExtendedWidth: 220,
      labelType: NavigationRailLabelType.all,
      leading: const Padding(
        padding: EdgeInsets.fromLTRB(16, 18, 16, 20),
        child: BrandMark(size: 40),
      ),
      onDestinationSelected: _selectTab,
      destinations: const [
        NavigationRailDestination(
          icon: _UrgentTasksIcon(selected: false),
          selectedIcon: _UrgentTasksIcon(selected: true),
          label: Text('Tugas'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school_rounded),
          label: Text('Matkul'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.groups_outlined),
          selectedIcon: Icon(Icons.groups_rounded),
          label: Text('Kelompok'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings_rounded),
          label: Text('Pengaturan'),
        ),
      ],
    );
  }

  // =========================================================
  // BOTTOM NAVIGATION BAR
  // =========================================================

  Widget _buildBottomBar(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;

    final barColor = isLight ? Colors.white : scheme.surface;

    return Container(
      color: barColor,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 10),
        child: BottomAppBar(
          color: barColor,
          surfaceTintColor: Colors.transparent,
          elevation: 10,
          shadowColor: Colors.black.withValues(alpha: 0.10),
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                _buildNavItem(
                  context: context,
                  icon: Icons.checklist_outlined,
                  selectedIcon: Icons.checklist_rounded,
                  label: 'Tugas',
                  isActive: _tabIndex == 0,
                  onSelect: () => _selectTab(0),
                ),
                _buildNavItem(
                  context: context,
                  icon: Icons.school_outlined,
                  selectedIcon: Icons.school_rounded,
                  label: 'Matkul',
                  isActive: _tabIndex == 1,
                  onSelect: () => _selectTab(1),
                ),

                // Ruang khusus untuk FAB di tengah.
                const SizedBox(width: 68),

                _buildNavItem(
                  context: context,
                  icon: Icons.groups_outlined,
                  selectedIcon: Icons.groups_rounded,
                  label: 'Kelompok',
                  isActive: _tabIndex == 2,
                  onSelect: () => _selectTab(2),
                ),
                _buildNavItem(
                  context: context,
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings_rounded,
                  label: 'Pengaturan',
                  isActive: _tabIndex == 3,
                  onSelect: () => _selectTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required bool isActive,
    required VoidCallback onSelect,
  }) {
    final scheme = Theme.of(context).colorScheme;

    const activeColor = Color(0xFF0866E9);
    final inactiveColor = scheme.onSurfaceVariant;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        child: InkWell(
          onTap: onSelect,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 2,
              vertical: 2,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? activeColor.withValues(alpha: 0.10)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    isActive ? selectedIcon : icon,
                    size: 23,
                    color: isActive ? activeColor : inactiveColor,
                  ),
                ),
                const SizedBox(height: 2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isActive ? activeColor : inactiveColor,
                        fontSize: 10.5,
                        height: 1.1,
                        fontWeight:
                            isActive ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // FLOATING ACTION BUTTON
  // =========================================================

  Widget _buildFloatingActionButton(
    BuildContext context,
    WidgetRef ref,
  ) {
    return SizedBox(
      width: 66,
      height: 66,
      child: FloatingActionButton(
        onPressed: () => TaskEditorSheet.show(context),
        tooltip: 'Tambah tugas',
        backgroundColor: const Color(0xFF0866E9),
        foregroundColor: Colors.white,
        elevation: 4,
        highlightElevation: 6,
        shape: const CircleBorder(),
        child: const Icon(
          Icons.add_rounded,
          size: 30,
        ),
      ),
    );
  }
}

// =============================================================
// URGENT TASK ICON
// =============================================================

class _UrgentTasksIcon extends ConsumerWidget {
  const _UrgentTasksIcon({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const icon = Icon(Icons.checklist_rounded);

    final count = ref.watch(urgentTaskCountProvider);

    if (count <= 0) return icon;

    final scheme = Theme.of(context).colorScheme;

    return Badge.count(
      count: count,
      backgroundColor: scheme.error,
      textColor: scheme.onError,
      child: icon,
    );
  }
}

// =============================================================
// LOCK SCREEN
// =============================================================

class _LockScreen extends StatelessWidget {
  const _LockScreen({
    super.key,
    required this.checking,
    required this.onUnlock,
  });

  final bool checking;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    const primaryBlue = Color(0xFF0866E9);

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 28,
              vertical: 32,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 360,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // APP BRANDING
                  Image.asset(
                    'assets/images/app_icon.png',
                    width: 76,
                    height: 76,
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Acikiwir Tasks',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      color: scheme.onSurface,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Ruang sederhana untuk mengatur aktivitasmu.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 52),

                  // AUTHENTICATION STATUS
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: checking
                        ? Column(
                            key: const ValueKey('checking'),
                            children: [
                              const SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'Menyiapkan aplikasi...',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            key: const ValueKey('locked'),
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: primaryBlue.withValues(
                                    alpha: 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Icon(
                                  Icons.fingerprint_rounded,
                                  size: 32,
                                  color: primaryBlue,
                                ),
                              ),
                              const SizedBox(height: 22),
                              Text(
                                'Selamat datang kembali',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Buka kunci untuk melanjutkan aktivitasmu.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 28),
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: FilledButton.icon(
                                  onPressed: onUnlock,
                                  icon: const Icon(
                                    Icons.fingerprint_rounded,
                                    size: 21,
                                  ),
                                  label: const Text(
                                    'Buka Acikiwir',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: scheme.primary,
                                    foregroundColor: scheme.onPrimary,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),

                  const SizedBox(height: 56),

                  // SECURITY INFORMATION
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        size: 15,
                        color: scheme.onSurfaceVariant.withValues(
                          alpha: 0.75,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Privasi dan keamanan tetap terjaga.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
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
