import 'package:acikiwir_tasks/app.dart';
import 'package:acikiwir_tasks/core/security/app_lock_service.dart';
import 'package:acikiwir_tasks/core/theme/app_theme.dart';
import 'package:acikiwir_tasks/domain/models/course.dart';
import 'package:acikiwir_tasks/domain/models/group.dart';
import 'package:acikiwir_tasks/domain/models/hlc.dart';
import 'package:acikiwir_tasks/domain/models/personal_task.dart';
import 'package:acikiwir_tasks/features/courses/course_detail_screen.dart';
import 'package:acikiwir_tasks/features/courses/courses_screen.dart';
import 'package:acikiwir_tasks/features/dashboard/priority_dashboard_screen.dart';
import 'package:acikiwir_tasks/features/dashboard/task_editor_sheet.dart';
import 'package:acikiwir_tasks/features/groups/group_board_screen.dart';
import 'package:acikiwir_tasks/features/groups/group_detail_screen.dart';
import 'package:acikiwir_tasks/features/moodle/submission_screen.dart';
import 'package:acikiwir_tasks/features/settings/settings_screen.dart';
import 'package:acikiwir_tasks/features/tasks/moodle_task_sheet.dart';
import 'package:acikiwir_tasks/providers.dart';
import 'package:acikiwir_tasks/services/moodle/moodle_account_store.dart';
import 'package:acikiwir_tasks/services/moodle/moodle_client.dart';
import 'package:acikiwir_tasks/services/moodle/moodle_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _FakeTasks extends PersonalTasksNotifier {
  _FakeTasks(this.tasks);
  final List<PersonalTask> tasks;
  @override
  Future<List<PersonalTask>> build() async => tasks;
}

class _FakeCourses extends CoursesNotifier {
  _FakeCourses(this.courses);
  final List<Course> courses;
  @override
  Future<List<Course>> build() async => courses;
}

class _FakeGroups extends GroupsNotifier {
  _FakeGroups(this.groups);
  final List<TaskGroup> groups;
  @override
  Future<List<TaskGroup>> build() async => groups;
}

class _FakeMoodle extends MoodleAccountNotifier {
  _FakeMoodle(this.account);
  final MoodleAccount? account;
  @override
  Future<MoodleAccount?> build() async => account;
}

class _FakeTheme extends ThemeModeNotifier {
  @override
  Future<ThemeMode> build() async => ThemeMode.system;
}

class _FakeLockService extends AppLockService {
  @override
  Future<bool> authenticateIfEnabled() async => true;

  @override
  Future<bool> isAppLockEnabled() async => false;
}

class _FakeSubmissions extends MoodleSubmissionService {
  _FakeSubmissions()
      : super(
          session: MoodleSession(
            client: MoodleClient(baseUrl: 'https://moodle.example.edu'),
            store: MoodleAccountStore(),
          ),
        );

  @override
  Future<SubmissionContext> load({
    required int assignId,
    required int courseId,
  }) async =>
      SubmissionContext(
        assignment: MoodleAssignment(
          id: assignId,
          cmid: 9001,
          courseId: courseId,
          name: 'Laporan',
          dueDate: DateTime.now().add(const Duration(days: 2)),
          config: const MoodleSubmissionConfig(
            fileEnabled: true,
            maxFiles: 2,
            maxBytes: 5242880,
            fileTypes: '.pdf,.docx',
            textEnabled: true,
            wordLimit: 300,
            requireSubmitButton: true,
            requireStatement: true,
            statement: 'Tugas ini adalah karya saya sendiri.',
          ),
        ),
        state: const MoodleSubmissionState(
          status: 'draft',
          canEdit: true,
          files: [
            MoodleFile(
              name: 'laporan_v1.pdf',
              size: 312000,
              url: 'https://moodle.example.edu/webservice/pluginfile.php/1/a/laporan_v1.pdf',
            ),
          ],
          onlineTextHtml: '<p>Ringkasan hasil praktikum.</p>',
        ),
      );
}

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final now = DateTime.now();
  final hlc = Hlc(wallTimeMs: now.millisecondsSinceEpoch, counter: 0, nodeId: 'n');
  final group = TaskGroup(
    id: 'g1',
    idHash: 'h1',
    name: 'Kelompok Tugas Akhir yang Namanya Panjang Sekali',
    groupKeyB64: 'key',
    createdAt: now,
  );
  final member = GroupMember(
    groupId: 'g1',
    memberId: 'm1',
    displayName: 'Nama Anggota yang Panjang Sekali',
    role: 'creator',
    joinedAt: now,
    hlc: hlc,
  );
  final courses = [
    Course(
      id: 'c1',
      name: 'Pemrograman Mobile Lanjut Semester Lima',
      source: ItemSource.moodle,
      externalId: '12',
      createdAt: now,
      updatedAt: now,
    ),
    Course(id: 'c2', name: 'Basis Data', createdAt: now, updatedAt: now),
  ];
  final tasks = [
    PersonalTask(
      id: 't1',
      title: 'Laporan praktikum basis data yang judulnya panjang sekali sampai dua baris',
      course: 'Pemrograman Mobile Lanjut Semester Lima',
      courseId: 'c1',
      source: ItemSource.moodle,
      kind: TaskKind.assign,
      externalId: '501',
      submissionStatus: 'new',
      dueAt: now.add(const Duration(hours: 3)),
      notes: 'catatan',
      createdAt: now,
      updatedAt: now,
    ),
    PersonalTask(
      id: 't2',
      title: 'Kuis statistik yang punya judul lumayan panjang juga',
      course: 'Basis Data',
      courseId: 'c2',
      source: ItemSource.manual,
      kind: TaskKind.quiz,
      dueAt: now.subtract(const Duration(days: 2)),
      meta: const {
        'timeLimit': 1800,
        'attemptsAllowed': 2,
        'attemptsUsed': 0,
        'maxGrade': 100,
      },
      createdAt: now,
      updatedAt: now,
    ),
  ];
  final groupTasks = [
    GroupTask(
      id: 'gt1',
      groupId: 'g1',
      title: 'Presentasi progres minggu ini yang judulnya panjang',
      description: 'Deskripsi',
      assigneeId: 'm1',
      dueAt: now.add(const Duration(days: 1)),
      hlc: hlc,
      updatedBy: 'm1',
    ),
    GroupTask(
      id: 'gt2',
      groupId: 'g1',
      title: 'Selesai',
      assigneeId: 'm1',
      isCompleted: true,
      completedAt: now,
      hlc: hlc,
      updatedBy: 'm1',
    ),
  ];
  final finishedQuiz = PersonalTask(
    id: 'q-done',
    title: 'Kuis 1: ERD',
    course: 'Basis Data',
    courseId: 'c2',
    source: ItemSource.moodle,
    kind: TaskKind.quiz,
    externalId: 'quiz:31',
    submissionStatus: 'finished',
    isCompleted: true,
    completedAt: now,
    dueAt: now.subtract(const Duration(days: 1)),
    description: 'Materi pertemuan 1 sampai 3.',
    meta: const {
      'timeLimit': 1800,
      'attemptsAllowed': 2,
      'attemptsUsed': 1,
      'grade': 85.5,
      'maxGrade': 100,
    },
    createdAt: now,
    updatedAt: now,
  );
  final assignmentTask = tasks.first.copyWith(
    submissionStatus: 'draft',
    meta: const {'courseId': 12, 'cmid': 9001},
  );

  Widget scope(Widget screen, {double textScale = 1.0}) {
    return ProviderScope(
      overrides: [
        personalTasksProvider.overrideWith(() => _FakeTasks(tasks)),
        coursesProvider.overrideWith(() => _FakeCourses(courses)),
        groupsProvider.overrideWith(() => _FakeGroups([group])),
        groupTasksProvider('g1').overrideWith((ref) async => groupTasks),
        groupMembersProvider('g1').overrideWith((ref) async => [member]),
        allGroupTasksProvider.overrideWith((ref) async => [(group, groupTasks.first)]),
        moodleAccountProvider.overrideWith(() => _FakeMoodle(null)),
        moodleSubmissionServiceProvider.overrideWithValue(_FakeSubmissions()),
        activeDaysProvider.overrideWith((ref) async => 12),
        themeModeProvider.overrideWith(_FakeTheme.new),
        savedDisplayNameProvider.overrideWith((ref) async => 'Andi'),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: screen,
      ),
    );
  }

  final sizes = <(String, Size)>[
    ('small', const Size(304, 600)),
    ('360', const Size(360, 640)),
    ('large', const Size(412, 915)),
    ('landscape', const Size(667, 375)),
  ];

  Future<void> probe(
    WidgetTester tester,
    String name,
    Widget screen, {
    String? tapText,
  }) async {
    for (final (sizeName, size) in sizes) {
      for (final scale in [1.0, 1.3, 1.5, 2.0]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(scope(screen, textScale: scale));
        await tester.pumpAndSettle();

        if (tapText != null) {
          final button = find.text(tapText);
          if (button.evaluate().isNotEmpty) {
            await tester.tap(button.first);
            await tester.pumpAndSettle();
          }
        }

        final errors = <Object>[];
        Object? error;
        while ((error = tester.takeException()) != null) {
          errors.add(error!);
        }
        for (final e in errors) {
          // ignore: avoid_print
          print('LAYOUT FAIL [$name] $sizeName scale=$scale -> $e');
        }
        expect(
          errors,
          isEmpty,
          reason: '$name at $sizeName scale=$scale should not overflow',
        );

        await tester.pumpWidget(const SizedBox());
      }
    }
    tester.view.reset();
  }

  testWidgets('dashboard fits', (tester) async {
    await probe(tester, 'dashboard', const PriorityDashboardScreen());
  });

  testWidgets('courses fits', (tester) async {
    await probe(tester, 'courses', const CoursesScreen());
  });

  testWidgets('moodle login sheet fits', (tester) async {
    await probe(tester, 'moodle-login', const CoursesScreen(),
        tapText: 'Hubungkan Moodle');
  });

  testWidgets('course detail fits', (tester) async {
    await probe(tester, 'course-detail', const CourseDetailScreen(courseId: 'c1'));
  });

  testWidgets('group board fits', (tester) async {
    await probe(tester, 'group-board', const GroupBoardScreen());
  });

  testWidgets('group create sheet fits', (tester) async {
    await probe(tester, 'group-create', const GroupBoardScreen(),
        tapText: 'Buat kelompok');
  });

  testWidgets('group join sheet fits', (tester) async {
    await probe(tester, 'group-join', const GroupBoardScreen(),
        tapText: 'Gabung');
  });

  testWidgets('group detail fits', (tester) async {
    await probe(tester, 'group-detail', const GroupDetailScreen(groupId: 'g1'));
  });

  testWidgets('settings fits', (tester) async {
    await probe(tester, 'settings', const SettingsScreen());
  });

  testWidgets('task editor sheet fits', (tester) async {
    await probe(tester, 'task-editor', const _SheetHost(), tapText: 'open');
  });

  testWidgets('submission screen fits', (tester) async {
    await probe(tester, 'submission', SubmissionScreen(task: assignmentTask));
  });

  testWidgets('moodle task sheet fits', (tester) async {
    await probe(tester, 'moodle-task', _MoodleSheetHost(task: finishedQuiz));
  });

  testWidgets('app rail stays compact on wide screens', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          personalTasksProvider.overrideWith(() => _FakeTasks(tasks)),
          coursesProvider.overrideWith(() => _FakeCourses(courses)),
          groupsProvider.overrideWith(() => _FakeGroups([group])),
          moodleAccountProvider.overrideWith(() => _FakeMoodle(null)),
          activeDaysProvider.overrideWith((ref) async => 12),
          themeModeProvider.overrideWith(_FakeTheme.new),
          savedDisplayNameProvider.overrideWith((ref) async => 'Andi'),
          appLockServiceProvider.overrideWithValue(_FakeLockService()),
        ],
        child: const AcikiwirApp(),
      ),
    );
    await tester.pumpAndSettle();

    final rail = find.byType(NavigationRail);
    expect(rail, findsOneWidget);
    expect(tester.getSize(rail).width, lessThan(200));
  });
}

class _SheetHost extends StatelessWidget {
  const _SheetHost();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: FilledButton(
            onPressed: () => TaskEditorSheet.show(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
  }
}

class _MoodleSheetHost extends StatelessWidget {
  const _MoodleSheetHost({required this.task});

  final PersonalTask task;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder: (context) => MoodleTaskSheet(
          task: task,
          messenger: ScaffoldMessenger.of(context),
        ),
      ),
    );
  }
}
