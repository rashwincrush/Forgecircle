import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/events/event_detail_screen.dart';
import 'package:forgecircle_mobile/features/events/event_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockEventRepository extends Mock implements EventRepository {}

void main() {
  late AppDatabase db;
  late EventRepository repo;

  setUpAll(() {
    registerFallbackValue('');
  });

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = EventRepository(
      db: db,
      supabase:
          SupabaseClient('https://placeholder.supabase.co', 'placeholder'),
    );
  });

  tearDown(() async {
    await db.close();
  });

  /// Pumps [EventDetailScreen] backed by the real in-memory [repo].
  Future<void> pumpScreen(
    WidgetTester tester, {
    required String eventId,
  }) async {
    final container = ProviderContainer(
      overrides: [
        eventRepositoryProvider.overrideWith((ref) => repo),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: EventDetailScreen(eventId: eventId),
        ),
      ),
    );
  }

  /// Pumps [EventDetailScreen] with a custom [EventRepository] override.
  Future<void> pumpScreenWithRepo(
    WidgetTester tester, {
    required String eventId,
    required EventRepository repository,
  }) async {
    final container = ProviderContainer(
      overrides: [
        eventRepositoryProvider.overrideWith((ref) => repository),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: EventDetailScreen(eventId: eventId),
        ),
      ),
    );
  }

  group('EventDetailScreen — loading state', () {
    testWidgets('renders CircularProgressIndicator while event is loading',
        (tester) async {
      final mockRepo = _MockEventRepository();
      when(() => mockRepo.fetchById(any()))
          .thenAnswer((_) => Completer<Event?>().future);

      await pumpScreenWithRepo(tester, eventId: 'e1', repository: mockRepo);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('EventDetailScreen — loaded state', () {
    testWidgets('renders app bar title "Event Details"', (tester) async {
      await _insertEvent(db, id: 'e1', title: 'Test Event');

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('Event Details'), findsOneWidget);
    });

    testWidgets('renders event title', (tester) async {
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Flutter Workshop',
        description: 'Learn Flutter basics.',
      );

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('Flutter Workshop'), findsOneWidget);
    });

    testWidgets('renders description in About section', (tester) async {
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Networking Night',
        description: 'Meet fellow alumni and expand your network.',
      );

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('About'), findsOneWidget);
      expect(
        find.text('Meet fellow alumni and expand your network.'),
        findsOneWidget,
      );
    });

    testWidgets('renders Date & Time section with start, end, and duration',
        (tester) async {
      final start = DateTime(2026, 3, 15, 10);
      final end = DateTime(2026, 3, 15, 12);

      await _insertEvent(
        db,
        id: 'e1',
        title: 'Conference',
        startDate: start,
        endDate: end,
      );

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('Date & Time'), findsOneWidget);
      expect(find.text('Starts'), findsOneWidget);
      expect(find.text('Ends'), findsOneWidget);
      expect(find.text('Duration'), findsOneWidget);
      // 2-hour difference → "2 hour(s)"
      expect(find.text('2 hour(s)'), findsOneWidget);
    });

    testWidgets('renders Details section with venue, max attendees, organizer',
        (tester) async {
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Meetup',
        description: 'A meetup.',
        venue: 'Main Hall',
        organizerId: 'John Doe',
        maxAttendees: 100,
      );

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Venue'), findsOneWidget);
      expect(find.text('Main Hall'), findsOneWidget);
      expect(find.text('Max Attendees'), findsOneWidget);
      expect(find.text('100'), findsOneWidget);
      expect(find.text('Organizer'), findsOneWidget);
      expect(find.text('John Doe'), findsOneWidget);
    });

    testWidgets('renders category and event type chips', (tester) async {
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Career Fair',
        description: 'A career fair.',
        category: 'Career',
        eventType: 'workshop',
      );

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('Career'), findsOneWidget);
      // _formatLabel capitalizes first letter: 'workshop' → 'Workshop'
      expect(find.text('Workshop'), findsOneWidget);
    });

    testWidgets('renders RSVP button', (tester) async {
      await _insertEvent(db, id: 'e1', title: 'Event', description: 'Desc.');

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('RSVP'), findsOneWidget);
    });

    testWidgets('renders featured star icon when event is featured',
        (tester) async {
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Featured Gala',
        description: 'A featured event.',
        isFeatured: true,
      );

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.star), findsOneWidget);
    });

    testWidgets('renders Virtual chip and Join button for virtual events',
        (tester) async {
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Virtual Summit',
        description: 'Online event.',
        isVirtual: true,
        virtualLink: 'https://zoom.us/j/123',
        venue: 'Zoom Meeting',
      );

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('Virtual'), findsOneWidget);
      expect(find.text('Join'), findsOneWidget);
    });

    testWidgets('does not render Join button for non-virtual events',
        (tester) async {
      await _insertEvent(db, id: 'e1', title: 'In-Person', description: 'Desc.');

      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('Join'), findsNothing);
    });
  });

  group('EventDetailScreen — error state', () {
    testWidgets('renders error message and retry button when event not found',
        (tester) async {
      await pumpScreen(tester, eventId: 'nonexistent');
      await tester.pumpAndSettle();

      expect(find.text('Event not found'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('renders error message when fetchById throws', (tester) async {
      final mockRepo = _MockEventRepository();
      when(() => mockRepo.fetchById(any()))
          .thenThrow(Exception('Network error'));

      await pumpScreenWithRepo(tester, eventId: 'e1', repository: mockRepo);
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.textContaining('Network error'), findsOneWidget);
    });

    testWidgets('retry button reloads event data', (tester) async {
      // Use eventId 'e1' but don't insert the event yet — triggers "not found".
      await pumpScreen(tester, eventId: 'e1');
      await tester.pumpAndSettle();

      expect(find.text('Event not found'), findsOneWidget);

      // Insert the event, then tap retry.
      await _insertEvent(db, id: 'e1', title: 'Newly Added Event');
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Newly Added Event'), findsOneWidget);
      expect(find.text('Event not found'), findsNothing);
    });
  });
}

/// Inserts an event row into the in-memory [AppDatabase] for testing.
Future<void> _insertEvent(
  AppDatabase db, {
  required String id,
  required String title,
  DateTime? startDate,
  DateTime? endDate,
  String? description,
  String? venue,
  String? category,
  String? eventType,
  bool? isFeatured,
  bool? isPublished,
  bool? isVirtual,
  String? virtualLink,
  String? organizerId,
  int? maxAttendees,
  DateTime? deletedAt,
}) async {
  final start = startDate ?? DateTime.now().add(const Duration(days: 1));
  final end = endDate ?? start.add(const Duration(hours: 2));
  await db.into(db.events).insert(
        EventsCompanion.insert(
          id: id,
          title: title,
          startDate: start,
          endDate: end,
          description: Value(description),
          venue: Value(venue),
          category: Value(category ?? 'General'),
          eventType: Value(eventType ?? 'networking'),
          isFeatured: Value(isFeatured ?? false),
          isPublished: Value(isPublished ?? true),
          isVirtual: Value(isVirtual ?? false),
          virtualLink: Value(virtualLink),
          organizerId: Value(organizerId),
          maxAttendees: Value(maxAttendees),
          deletedAt: Value(deletedAt),
        ),
      );
}
