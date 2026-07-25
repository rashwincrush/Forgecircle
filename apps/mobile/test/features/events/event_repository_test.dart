import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/database/app_database.dart';
import 'package:forgecircle_mobile/features/events/event_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late AppDatabase db;
  late EventRepository repo;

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

  group('EventRepository.fetchPage', () {
    test('returns empty page when no events', () async {
      final page = await repo.fetchPage(filter: const EventFilter());

      expect(page.events, isEmpty);
      expect(page.hasMore, isFalse);
    });

    test('returns events ordered by startDate ascending', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Later Event',
        startDate: now.add(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 2, hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Sooner Event',
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );

      final page = await repo.fetchPage(filter: const EventFilter());

      expect(page.events.length, 2);
      expect(page.events[0].title, 'Sooner Event');
      expect(page.events[1].title, 'Later Event');
    });

    test('paginates correctly', () async {
      final now = DateTime.now();
      for (var i = 0; i < 5; i++) {
        await _insertEvent(
          db,
          id: 'e$i',
          title: 'Event $i',
          startDate: now.add(Duration(days: i + 1)),
          endDate: now.add(Duration(days: i + 1, hours: 2)),
        );
      }

      final page1 = await repo.fetchPage(
        filter: const EventFilter(),
        limit: 2,
      );
      expect(page1.events.length, 2);
      expect(page1.hasMore, isTrue);

      final page2 = await repo.fetchPage(
        filter: const EventFilter(),
        offset: 4,
        limit: 2,
      );
      expect(page2.events.length, 1);
      expect(page2.hasMore, isFalse);
    });

    test('filters by search query on title', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Flutter Workshop',
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Networking Night',
        startDate: now.add(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 2, hours: 2)),
      );

      final page = await repo.fetchPage(
        filter: const EventFilter(searchQuery: 'flutter'),
      );

      expect(page.events.length, 1);
      expect(page.events[0].title, 'Flutter Workshop');
    });

    test('filters by category', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Event 1',
        category: 'Career',
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Event 2',
        category: 'Social',
        startDate: now.add(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 2, hours: 2)),
      );

      final page = await repo.fetchPage(
        filter: const EventFilter(category: 'Career'),
      );

      expect(page.events.length, 1);
      expect(page.events[0].title, 'Event 1');
    });

    test('filters by event type', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Event 1',
        eventType: 'workshop',
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Event 2',
        eventType: 'webinar',
        startDate: now.add(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 2, hours: 2)),
      );

      final page = await repo.fetchPage(
        filter: const EventFilter(eventType: 'workshop'),
      );

      expect(page.events.length, 1);
      expect(page.events[0].title, 'Event 1');
    });

    test('filters by featured only', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Featured Event',
        isFeatured: true,
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Regular Event',
        isFeatured: false,
        startDate: now.add(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 2, hours: 2)),
      );

      final page = await repo.fetchPage(
        filter: const EventFilter(isFeaturedOnly: true),
      );

      expect(page.events.length, 1);
      expect(page.events[0].title, 'Featured Event');
    });

    test('filters by date range', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'In Range',
        startDate: now.add(const Duration(days: 5)),
        endDate: now.add(const Duration(days: 5, hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Out of Range',
        startDate: now.add(const Duration(days: 30)),
        endDate: now.add(const Duration(days: 30, hours: 2)),
      );

      final page = await repo.fetchPage(
        filter: EventFilter(
          dateRange: EventDateRange(
            start: now.add(const Duration(days: 3)),
            end: now.add(const Duration(days: 10)),
          ),
        ),
      );

      expect(page.events.length, 1);
      expect(page.events[0].title, 'In Range');
    });

    test('excludes unpublished events', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Published',
        isPublished: true,
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Unpublished',
        isPublished: false,
        startDate: now.add(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 2, hours: 2)),
      );

      final page = await repo.fetchPage(filter: const EventFilter());

      expect(page.events.length, 1);
      expect(page.events[0].title, 'Published');
    });

    test('excludes soft-deleted events', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Active',
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Deleted',
        deletedAt: DateTime.now(),
        startDate: now.add(const Duration(days: 2)),
        endDate: now.add(const Duration(days: 2, hours: 2)),
      );

      final page = await repo.fetchPage(filter: const EventFilter());

      expect(page.events.length, 1);
      expect(page.events[0].title, 'Active');
    });
  });

  group('EventRepository.fetchById', () {
    test('returns event by id', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Test Event',
        description: 'A great event',
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );

      final event = await repo.fetchById('e1');

      expect(event, isNotNull);
      expect(event!.title, 'Test Event');
      expect(event.description, 'A great event');
    });

    test('returns null for non-existent id', () async {
      final event = await repo.fetchById('nonexistent');

      expect(event, isNull);
    });

    test('returns null for soft-deleted event', () async {
      final now = DateTime.now();
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Deleted',
        deletedAt: DateTime.now(),
        startDate: now.add(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 1, hours: 2)),
      );

      final event = await repo.fetchById('e1');

      expect(event, isNull);
    });
  });

  group('EventRepository.fetchByDate', () {
    test('returns events for a specific day', () async {
      final day = DateTime(2026, 3, 15, 10);
      await _insertEvent(
        db,
        id: 'e1',
        title: 'Morning Event',
        startDate: day,
        endDate: day.add(const Duration(hours: 2)),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'Afternoon Event',
        startDate: day.add(const Duration(hours: 4)),
        endDate: day.add(const Duration(hours: 6)),
      );
      await _insertEvent(
        db,
        id: 'e3',
        title: 'Next Day Event',
        startDate: day.add(const Duration(days: 1)),
        endDate: day.add(const Duration(days: 1, hours: 2)),
      );

      final events = await repo.fetchByDate(DateTime(2026, 3, 15));

      expect(events.length, 2);
      expect(events[0].title, 'Morning Event');
      expect(events[1].title, 'Afternoon Event');
    });
  });

  group('EventRepository.fetchByMonth', () {
    test('returns events for a specific month', () async {
      await _insertEvent(
        db,
        id: 'e1',
        title: 'March Event 1',
        startDate: DateTime(2026, 3, 5),
        endDate: DateTime(2026, 3, 5, 2),
      );
      await _insertEvent(
        db,
        id: 'e2',
        title: 'March Event 2',
        startDate: DateTime(2026, 3, 20),
        endDate: DateTime(2026, 3, 20, 2),
      );
      await _insertEvent(
        db,
        id: 'e3',
        title: 'April Event',
        startDate: DateTime(2026, 4),
        endDate: DateTime(2026, 4, 1, 2),
      );

      final events = await repo.fetchByMonth(2026, 3);

      expect(events.length, 2);
      expect(events[0].title, 'March Event 1');
      expect(events[1].title, 'March Event 2');
    });
  });

  group('EventFilter', () {
    test('isEmpty returns true when no filters active', () {
      const filter = EventFilter();
      expect(filter.isEmpty, isTrue);
    });

    test('isEmpty returns false when search query is set', () {
      const filter = EventFilter(searchQuery: 'test');
      expect(filter.isEmpty, isFalse);
    });

    test('isEmpty returns false when isFeaturedOnly is true', () {
      const filter = EventFilter(isFeaturedOnly: true);
      expect(filter.isEmpty, isFalse);
    });

    test('copyWith preserves unchanged values', () {
      const filter = EventFilter(searchQuery: 'test', category: 'Career');
      final updated = filter.copyWith(isFeaturedOnly: true);

      expect(updated.searchQuery, 'test');
      expect(updated.category, 'Career');
      expect(updated.isFeaturedOnly, isTrue);
    });
  });
}

Future<void> _insertEvent(
  AppDatabase db, {
  required String id,
  required String title,
  required DateTime startDate,
  required DateTime endDate,
  String? description,
  String? venue,
  String? category,
  String? eventType,
  bool? isFeatured,
  bool? isPublished,
  DateTime? deletedAt,
}) async {
  await db.into(db.events).insert(
        EventsCompanion.insert(
          id: id,
          title: title,
          startDate: startDate,
          endDate: endDate,
          description: Value(description),
          venue: Value(venue),
          category: Value(category ?? 'General'),
          eventType: Value(eventType ?? 'networking'),
          isFeatured: Value(isFeatured ?? false),
          isPublished: Value(isPublished ?? true),
          deletedAt: Value(deletedAt),
        ),
      );
}
