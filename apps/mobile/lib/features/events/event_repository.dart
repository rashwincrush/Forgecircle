import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Filter criteria for the events list.
class EventFilter {
  const EventFilter({
    this.searchQuery,
    this.category,
    this.eventType,
    this.dateRange,
    this.isUpcomingOnly = true,
    this.isFeaturedOnly = false,
  });

  /// Text search across title, description, venue.
  final String? searchQuery;

  /// Filter by category.
  final String? category;

  /// Filter by event type (networking, workshop, webinar, etc.).
  final String? eventType;

  /// Filter by date range. If null, no date filter is applied.
  final EventDateRange? dateRange;

  /// Show only upcoming events (startDate >= now). Defaults to true.
  final bool isUpcomingOnly;

  /// Show only featured events.
  final bool isFeaturedOnly;

  /// Returns true if no filters are active (except isUpcomingOnly).
  bool get isEmpty =>
      (searchQuery == null || searchQuery!.isEmpty) &&
      category == null &&
      eventType == null &&
      dateRange == null &&
      !isFeaturedOnly;

  EventFilter copyWith({
    String? searchQuery,
    String? category,
    String? eventType,
    EventDateRange? dateRange,
    bool? isUpcomingOnly,
    bool? isFeaturedOnly,
  }) {
    return EventFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      category: category ?? this.category,
      eventType: eventType ?? this.eventType,
      dateRange: dateRange ?? this.dateRange,
      isUpcomingOnly: isUpcomingOnly ?? this.isUpcomingOnly,
      isFeaturedOnly: isFeaturedOnly ?? this.isFeaturedOnly,
    );
  }
}

/// A date range for filtering events.
class EventDateRange {
  const EventDateRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

/// A page of event results with pagination metadata.
class EventPage {
  const EventPage({
    required this.events,
    required this.hasMore,
    required this.nextOffset,
  });

  final List<Event> events;
  final bool hasMore;
  final int nextOffset;
}

/// Repository for browsing events.
///
/// Reads from the local Drift cache (populated by [syncEvents]) and
/// supports search, filter, pagination, and date-based queries for
/// the calendar view.
class EventRepository {
  EventRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  /// Page size for pagination.
  static const int pageSize = 20;

  /// Fetches a page of events from the local cache.
  Future<EventPage> fetchPage({
    required EventFilter filter,
    int offset = 0,
    int limit = pageSize,
  }) async {
    final query = db.select(db.events)
      ..limit(limit, offset: offset)
      ..orderBy([
        (u) => OrderingTerm(expression: u.startDate),
      ])
      ..where((u) => u.deletedAt.isNull() & u.isPublished.equals(true));

    if (filter.isUpcomingOnly) {
      query.where((u) => u.startDate.isBiggerOrEqualValue(DateTime.now()));
    }

    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = '%${filter.searchQuery!}%';
      query.where(
        (u) => u.title.like(q) | u.description.like(q) | u.venue.like(q),
      );
    }

    if (filter.category != null) {
      query.where((u) => u.category.equals(filter.category!));
    }

    if (filter.eventType != null) {
      query.where((u) => u.eventType.equals(filter.eventType!));
    }

    if (filter.dateRange != null) {
      query.where(
        (u) =>
            u.startDate.isBiggerOrEqualValue(filter.dateRange!.start) &
            u.startDate.isSmallerOrEqualValue(filter.dateRange!.end),
      );
    }

    if (filter.isFeaturedOnly) {
      query.where((u) => u.isFeatured.equals(true));
    }

    final results = await query.get();

    // Count total for pagination.
    final countQuery = db.selectOnly(db.events)
      ..addColumns([db.events.id.count()])
      ..where(
        db.events.deletedAt.isNull() & db.events.isPublished.equals(true),
      );

    if (filter.isUpcomingOnly) {
      countQuery.where(
        db.events.startDate.isBiggerOrEqualValue(DateTime.now()),
      );
    }
    if (filter.searchQuery != null && filter.searchQuery!.isNotEmpty) {
      final q = '%${filter.searchQuery!}%';
      countQuery.where(
        db.events.title.like(q) |
            db.events.description.like(q) |
            db.events.venue.like(q),
      );
    }
    if (filter.category != null) {
      countQuery.where(db.events.category.equals(filter.category!));
    }
    if (filter.eventType != null) {
      countQuery.where(db.events.eventType.equals(filter.eventType!));
    }
    if (filter.dateRange != null) {
      countQuery.where(
        db.events.startDate.isBiggerOrEqualValue(filter.dateRange!.start) &
            db.events.startDate.isSmallerOrEqualValue(filter.dateRange!.end),
      );
    }
    if (filter.isFeaturedOnly) {
      countQuery.where(db.events.isFeatured.equals(true));
    }

    final countRow = await countQuery.getSingle();
    final totalCount = countRow.read(db.events.id.count()) ?? 0;
    final hasMore = offset + results.length < totalCount;

    return EventPage(
      events: results,
      hasMore: hasMore,
      nextOffset: offset + results.length,
    );
  }

  /// Fetches a single event by ID from the local cache.
  Future<Event?> fetchById(String id) async {
    final query = db.select(db.events)
      ..where((u) => u.id.equals(id) & u.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  /// Fetches events for a specific date (calendar view).
  ///
  /// Returns events where startDate falls on the given day.
  Future<List<Event>> fetchByDate(DateTime date) async {
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    final query = db.select(db.events)
      ..orderBy([(u) => OrderingTerm(expression: u.startDate)])
      ..where(
        (u) =>
            u.deletedAt.isNull() &
            u.isPublished.equals(true) &
            u.startDate.isBiggerOrEqualValue(dayStart) &
            u.startDate.isSmallerThanValue(dayEnd),
      );

    return query.get();
  }

  /// Fetches events for a specific month (calendar view).
  ///
  /// Returns events where startDate falls within the given month.
  Future<List<Event>> fetchByMonth(int year, int month) async {
    final monthStart = DateTime(year, month);
    final monthEnd = DateTime(year, month + 1);

    final query = db.select(db.events)
      ..orderBy([(u) => OrderingTerm(expression: u.startDate)])
      ..where(
        (u) =>
            u.deletedAt.isNull() &
            u.isPublished.equals(true) &
            u.startDate.isBiggerOrEqualValue(monthStart) &
            u.startDate.isSmallerThanValue(monthEnd),
      );

    return query.get();
  }

  /// Syncs events from Supabase to the local Drift cache.
  ///
  /// Fetches published events and upserts them into the cache.
  /// Returns the number of events synced.
  Future<int> syncEvents({int limit = 100, int offset = 0}) async {
    try {
      final data = await supabase
          .from('events')
          .select('id, title, description, start_date, end_date, venue, '
              'is_virtual, virtual_link, organizer_id, featured_image_url, '
              'is_featured, category, max_attendees, is_published, slug, '
              'event_type, tenant_id, created_at, updated_at')
          .eq('is_published', true)
          .order('start_date', ascending: false)
          .range(offset, offset + limit - 1);

      if (data.isEmpty) return 0;

      await db.batch((b) {
        for (final row in data) {
          b.insert(
            db.events,
            EventsCompanion.insert(
              id: row['id'] as String,
              title: row['title'] as String,
              startDate: DateTime.parse(row['start_date'] as String),
              endDate: DateTime.parse(row['end_date'] as String),
              description: Value(row['description'] as String?),
              venue: Value(row['venue'] as String?),
              isVirtual: Value(row['is_virtual'] as bool? ?? false),
              virtualLink: Value(row['virtual_link'] as String?),
              organizerId: Value(row['organizer_id'] as String?),
              featuredImageUrl: Value(row['featured_image_url'] as String?),
              isFeatured: Value(row['is_featured'] as bool? ?? false),
              category: Value(row['category'] as String? ?? 'General'),
              maxAttendees: Value(row['max_attendees'] as int?),
              isPublished: Value(row['is_published'] as bool? ?? true),
              slug: Value(row['slug'] as String?),
              eventType: Value(row['event_type'] as String? ?? 'networking'),
              tenantId: Value(row['tenant_id'] as String?),
              createdAt: Value(
                row['created_at'] != null
                    ? DateTime.parse(row['created_at'] as String)
                    : null,
              ),
              updatedAt: Value(
                row['updated_at'] != null
                    ? DateTime.parse(row['updated_at'] as String)
                    : null,
              ),
            ),
            onConflict: DoUpdate(
              (old) => EventsCompanion(
                title: Value(row['title'] as String),
                startDate: Value(DateTime.parse(row['start_date'] as String)),
                endDate: Value(DateTime.parse(row['end_date'] as String)),
                description: Value(row['description'] as String?),
                venue: Value(row['venue'] as String?),
                isFeatured: Value(row['is_featured'] as bool? ?? false),
                isPublished: Value(row['is_published'] as bool? ?? true),
                updatedAt: Value(DateTime.now()),
              ),
            ),
          );
        }
      });

      return data.length;
    } on Exception {
      return 0;
    }
  }

  /// Checks if the current user has RSVP'd to an event.
  Future<bool> hasRsvped(String eventId) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return false;
    try {
      final data = await supabase
          .from('event_rsvps')
          .select('id')
          .eq('event_id', eventId)
          .eq('user_id', userId)
          .maybeSingle();
      return data != null;
    } on Exception {
      return false;
    }
  }

  /// RSVPs the current user to an event. Upserts into event_rsvps.
  Future<void> rsvp(String eventId, {String attendanceStatus = 'going'}) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Not authenticated');
    await supabase.from('event_rsvps').upsert({
      'event_id': eventId,
      'user_id': userId,
      'attendance_status': attendanceStatus,
      'wants_to_volunteer': false,
    }, onConflict: 'event_id,user_id');
  }

  /// Cancels the current user's RSVP to an event.
  Future<void> cancelRsvp(String eventId) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Not authenticated');
    await supabase
        .from('event_rsvps')
        .delete()
        .eq('event_id', eventId)
        .eq('user_id', userId);
  }

  /// Creates a new event in Supabase.
  /// Returns the created event ID, or null on failure.
  Future<String?> createEvent({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
    String? venue,
    String? virtualLink,
    String? category,
    String? eventType,
    int? maxAttendees,
    String? imageUrl,
  }) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Not authenticated');
    try {
      final data = await supabase.from('events').insert({
        'title': title,
        'description': description,
        'start_date': startDate.toUtc().toIso8601String(),
        'end_date': endDate.toUtc().toIso8601String(),
        'venue': venue,
        'virtual_link': virtualLink,
        'category': category,
        'event_type': eventType,
        'max_attendees': maxAttendees,
        'image_url': imageUrl,
        'organizer_id': userId,
        'is_published': true,
      }).select('id').single();
      return data['id'] as String?;
    } on Exception {
      return null;
    }
  }
}

/// Provides a singleton [EventRepository].
final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Provides an [EventRepository] backed by an in-memory database for testing.
final testEventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepository(
    db: ref.read(testDatabaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Current event filter state.
final eventFilterProvider = StateProvider.autoDispose<EventFilter>((ref) {
  return const EventFilter();
});
