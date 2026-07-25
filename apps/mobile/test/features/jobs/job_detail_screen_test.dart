import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/jobs/job_detail_screen.dart';
import 'package:forgecircle_mobile/features/jobs/job_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockJobRepository extends Mock implements JobRepository {}

void main() {
  late AppDatabase db;
  late JobRepository repo;

  setUpAll(() {
    registerFallbackValue('');
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = JobRepository(
      db: db,
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
    );
  });

  tearDown(() async {
    await db.close();
  });

  /// Pumps [JobDetailScreen] backed by the real in-memory [repo].
  Future<void> pumpScreen(
    WidgetTester tester, {
    required String jobId,
  }) async {
    final container = ProviderContainer(
      overrides: [
        jobRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: JobDetailScreen(jobId: jobId),
        ),
      ),
    );
  }

  /// Pumps [JobDetailScreen] with a custom [JobRepository] override.
  Future<void> pumpScreenWithRepo(
    WidgetTester tester, {
    required String jobId,
    required JobRepository repository,
  }) async {
    final container = ProviderContainer(
      overrides: [
        jobRepositoryProvider.overrideWith((ref) => repository),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: JobDetailScreen(jobId: jobId),
        ),
      ),
    );
  }

  group('JobDetailScreen — loading state', () {
    testWidgets('renders CircularProgressIndicator while job is loading',
        (tester) async {
      final mockRepo = _MockJobRepository();
      when(() => mockRepo.fetchById(any()))
          .thenAnswer((_) => Completer<Job?>().future);

      await pumpScreenWithRepo(tester, jobId: 'j1', repository: mockRepo);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('JobDetailScreen — loaded state', () {
    testWidgets('renders app bar title "Job Details"', (tester) async {
      await _insertJob(db, id: 'j1', title: 'Engineer', description: 'Desc.');

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Job Details'), findsOneWidget);
    });

    testWidgets('renders job title and company name', (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Senior Flutter Developer',
        companyName: 'ForgeCircle Inc.',
        description: 'Build amazing Flutter apps.',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Senior Flutter Developer'), findsOneWidget);
      expect(find.text('ForgeCircle Inc.'), findsOneWidget);
    });

    testWidgets('renders description section', (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Software Engineer',
        description: 'You will build and maintain software.',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Description'), findsOneWidget);
      expect(
        find.text('You will build and maintain software.'),
        findsOneWidget,
      );
    });

    testWidgets('renders requirements section when present', (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'DevOps Engineer',
        description: 'Manage infrastructure.',
        requirements: '3+ years of Kubernetes experience.',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Requirements'), findsOneWidget);
      expect(
        find.text('3+ years of Kubernetes experience.'),
        findsOneWidget,
      );
    });

    testWidgets('renders education section when present', (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Data Scientist',
        description: 'Analyze data.',
        educationRequired: 'Master degree in Computer Science.',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Education'), findsOneWidget);
      expect(
        find.text('Master degree in Computer Science.'),
        findsOneWidget,
      );
    });

    testWidgets('renders overview section with salary and contact',
        (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Product Manager',
        description: 'Lead product development.',
        salaryRange: '\$120k - \$150k',
        contactEmail: 'hr@forgecircle.com',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Salary'), findsOneWidget);
      expect(find.text('\$120k - \$150k'), findsOneWidget);
      expect(find.text('Contact'), findsOneWidget);
      expect(find.text('hr@forgecircle.com'), findsOneWidget);
    });

    testWidgets('renders location info chip', (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Designer',
        description: 'Design beautiful UIs.',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      // location defaults to 'Remote' in _insertJob helper
      expect(find.text('Remote'), findsOneWidget);
    });

    testWidgets('renders job type chip when jobType is set', (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Engineer',
        description: 'Build things.',
        jobType: 'full_time',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      // _formatLabel converts 'full_time' to 'Full Time'
      expect(find.text('Full Time'), findsOneWidget);
    });

    testWidgets('renders Apply Now button when applicationUrl is set',
        (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Engineer',
        description: 'Build things.',
        applicationUrl: 'https://example.com/apply',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Apply Now'), findsOneWidget);
    });

    testWidgets('does not render Apply Now button when no applicationUrl',
        (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Engineer',
        description: 'Build things.',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Apply Now'), findsNothing);
    });

    testWidgets('renders bookmark icon in app bar', (tester) async {
      await _insertJob(
        db,
        id: 'j1',
        title: 'Engineer',
        description: 'Build things.',
      );

      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.byTooltip('Bookmark'), findsOneWidget);
    });
  });

  group('JobDetailScreen — error state', () {
    testWidgets('renders error message and retry button when job not found',
        (tester) async {
      await pumpScreen(tester, jobId: 'nonexistent');
      await tester.pumpAndSettle();

      expect(find.text('Job not found'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('renders error message when fetchById throws', (tester) async {
      final mockRepo = _MockJobRepository();
      when(() => mockRepo.fetchById(any()))
          .thenThrow(Exception('Network error'));

      await pumpScreenWithRepo(tester, jobId: 'j1', repository: mockRepo);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.textContaining('Network error'), findsOneWidget);
    });

    testWidgets('retry button reloads job data', (tester) async {
      // Use jobId 'j1' but don't insert the job yet — triggers "not found".
      await pumpScreen(tester, jobId: 'j1');
      await tester.pumpAndSettle();

      expect(find.text('Job not found'), findsOneWidget);

      // Insert the job, then tap retry.
      await _insertJob(
        db,
        id: 'j1',
        title: 'Newly Added Job',
        description: 'Now available.',
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Newly Added Job'), findsOneWidget);
      expect(find.text('Job not found'), findsNothing);
    });
  });
}

/// Inserts a job row into the in-memory [AppDatabase] for testing.
Future<void> _insertJob(
  AppDatabase db, {
  required String id,
  required String title,
  String? companyName,
  String? jobType,
  String? description,
  String? requirements,
  String? salaryRange,
  String? applicationUrl,
  String? contactEmail,
  String? experienceLevel,
  String? industry,
  String? educationRequired,
  DateTime? deadline,
  DateTime? createdAt,
  bool? isActive,
  bool? isBookmarked,
  DateTime? deletedAt,
}) async {
  await db.into(db.jobs).insert(
        JobsCompanion.insert(
          id: id,
          title: title,
          location: 'Remote',
          companyName: Value(companyName),
          jobType: Value(jobType),
          description: Value(description),
          requirements: Value(requirements),
          salaryRange: Value(salaryRange),
          applicationUrl: Value(applicationUrl),
          contactEmail: Value(contactEmail),
          experienceLevel: Value(experienceLevel),
          industry: Value(industry),
          educationRequired: Value(educationRequired),
          deadline: Value(deadline),
          isActive: Value(isActive ?? true),
          isBookmarked: Value(isBookmarked ?? false),
          createdAt: Value(createdAt),
          deletedAt: Value(deletedAt),
        ),
      );
}
