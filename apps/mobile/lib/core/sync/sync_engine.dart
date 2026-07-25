import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../network/supabase_provider.dart';
import 'conflict_resolution_service.dart';
import 'sync_queue_repository.dart';

/// The result of a sync operation.
class SyncResult {
  const SyncResult({
    required this.entity,
    required this.processed,
    required this.succeeded,
    required this.failed,
    required this.conflicts,
    this.error,
  });

  final String entity;
  final int processed;
  final int succeeded;
  final int failed;
  final int conflicts;
  final String? error;

  bool get isSuccess => failed == 0 && conflicts == 0 && error == null;

  @override
  String toString() =>
      'SyncResult($entity: processed=$processed, succeeded=$succeeded, '
      'failed=$failed, conflicts=$conflicts)';
}

/// The result of a full syncAll operation.
class SyncAllResult {
  const SyncAllResult({required this.results, this.error});

  final List<SyncResult> results;
  final String? error;

  int get totalProcessed => results.fold(0, (sum, r) => sum + r.processed);
  int get totalSucceeded => results.fold(0, (sum, r) => sum + r.succeeded);
  int get totalFailed => results.fold(0, (sum, r) => sum + r.failed);
  int get totalConflicts => results.fold(0, (sum, r) => sum + r.conflicts);

  bool get isSuccess =>
      error == null && totalFailed == 0 && totalConflicts == 0;

  @override
  String toString() =>
      'SyncAllResult(processed=$totalProcessed, succeeded=$totalSucceeded, '
      'failed=$totalFailed, conflicts=$totalConflicts)';
}

/// The core sync engine that orchestrates offline write replay and
/// online data refresh.
///
/// Responsibilities:
/// - **processQueue()**: Processes pending sync queue entries by
///   replaying them to Supabase. Handles conflicts via
///   [ConflictResolutionService].
/// - **syncEntity()**: Pulls the latest data for a single entity
///   (profiles, jobs, events, groups) from Supabase into the local
///   Drift cache.
/// - **syncAll()**: Runs both queue processing and entity refresh
///   for all entities.
class SyncEngine {
  SyncEngine({
    required this.db,
    required this.supabase,
    required this.syncQueueRepo,
    required this.conflictService,
  });

  final AppDatabase db;
  final SupabaseClient supabase;
  final SyncQueueRepository syncQueueRepo;
  final ConflictResolutionService conflictService;

  /// The entities that the sync engine can refresh from Supabase.
  static const List<String> syncableEntities = [
    'profiles',
    'jobs',
    'events',
    'groups',
    'group_posts',
  ];

  bool _isSyncing = false;

  /// Returns true if a sync is currently in progress.
  bool get isSyncing => _isSyncing;

  /// Processes the sync queue by replaying pending entries to Supabase.
  ///
  /// Each entry is marked as processing, the operation is applied to
  /// Supabase, and the entry is marked as completed or failed. If a
  /// conflict is detected, it is handled by the [ConflictResolutionService].
  Future<SyncResult> processQueue({
    int batchSize = 20,
    String? entityFilter,
  }) async {
    int processed = 0;
    int succeeded = 0;
    int failed = 0;
    int conflicts = 0;

    final pending = await syncQueueRepo.fetchPending(limit: batchSize);

    for (final entry in pending) {
      if (entityFilter != null && entry.entity != entityFilter) continue;

      processed++;
      await syncQueueRepo.markProcessing(entry.id);

      try {
        final payload = _decodePayload(entry.payload);
        final result = await _applyOperation(
          entity: entry.entity,
          operation: entry.operation,
          recordId: entry.recordId,
          payload: payload,
        );

        if (result.conflictDetected && result.serverPayload != null) {
          final resolved = await conflictService.handleConflict(
            queueEntry: entry,
            serverPayload: result.serverPayload!,
          );
          if (resolved) {
            succeeded++;
          } else {
            conflicts++;
          }
        } else if (result.success) {
          await syncQueueRepo.markCompleted(entry.id);
          succeeded++;
        } else {
          await syncQueueRepo.markFailed(
            entry.id,
            result.error ?? 'Unknown error',
          );
          failed++;
        }
      } on Exception catch (e) {
        await syncQueueRepo.markFailed(entry.id, e.toString());
        failed++;
      }
    }

    return SyncResult(
      entity: entityFilter ?? 'queue',
      processed: processed,
      succeeded: succeeded,
      failed: failed,
      conflicts: conflicts,
    );
  }

  /// Syncs a single entity from Supabase to the local Drift cache.
  ///
  /// This is a read-only pull that refreshes the local cache with
  /// the latest server data. The actual implementation delegates to
  /// the entity-specific repository sync methods.
  Future<SyncResult> syncEntity(String entity) async {
    try {
      switch (entity) {
        case 'profiles':
          await _syncProfiles();
        case 'jobs':
          await _syncJobs();
        case 'events':
          await _syncEvents();
        case 'groups':
          await _syncGroups();
        case 'group_posts':
          // Group posts are synced per-group, not globally.
          // The sync engine skips this entity in syncAll.
          return SyncResult(
            entity: entity,
            processed: 0,
            succeeded: 0,
            failed: 0,
            conflicts: 0,
          );
        default:
          return SyncResult(
            entity: entity,
            processed: 0,
            succeeded: 0,
            failed: 0,
            conflicts: 0,
            error: 'Unknown entity: $entity',
          );
      }

      return SyncResult(
        entity: entity,
        processed: 1,
        succeeded: 1,
        failed: 0,
        conflicts: 0,
      );
    } on Exception catch (e) {
      return SyncResult(
        entity: entity,
        processed: 1,
        succeeded: 0,
        failed: 1,
        conflicts: 0,
        error: e.toString(),
      );
    }
  }

  /// Runs a full sync: processes the write queue first, then refreshes
  /// all entities from the server.
  Future<SyncAllResult> syncAll() async {
    if (_isSyncing) {
      return const SyncAllResult(
        results: [],
        error: 'Sync already in progress',
      );
    }

    _isSyncing = true;

    try {
      final results = <SyncResult>[];

      // 1. Process the write queue first (replay offline writes).
      final queueResult = await processQueue();
      results.add(queueResult);

      // 2. Refresh all entities from the server.
      for (final entity in syncableEntities) {
        if (entity == 'group_posts') continue; // synced per-group
        final result = await syncEntity(entity);
        results.add(result);
      }

      // 3. Clean up old completed/failed entries.
      await syncQueueRepo.cleanup();

      _isSyncing = false;
      return SyncAllResult(results: results);
    } on Exception catch (e) {
      _isSyncing = false;
      return SyncAllResult(results: [], error: e.toString());
    }
  }

  /// Applies a single write operation to Supabase.
  ///
  /// Returns an [_OperationResult] indicating success, conflict, or
  /// failure.
  Future<_OperationResult> _applyOperation({
    required String entity,
    required String operation,
    String? recordId,
    required Map<String, dynamic> payload,
  }) async {
    try {
      switch (operation) {
        case 'insert':
          await supabase.from(entity).insert(payload);
          return const _OperationResult(success: true);
        case 'update':
          if (recordId == null) {
            return const _OperationResult(
              success: false,
              error: 'Update requires a recordId',
            );
          }
          // Check for conflicts by fetching the server version.
          final serverRow = await supabase
              .from(entity)
              .select()
              .eq('id', recordId)
              .maybeSingle();

          if (serverRow != null) {
            final conflictDetected = conflictService.hasConflict(
              clientPayload: payload,
              serverPayload: serverRow,
            );
            if (conflictDetected) {
              return _OperationResult(
                success: false,
                conflictDetected: true,
                serverPayload: serverRow,
              );
            }
          }

          // No conflict — apply the update.
          await supabase.from(entity).update(payload).eq('id', recordId);
          return const _OperationResult(success: true);

        case 'delete':
          if (recordId == null) {
            return const _OperationResult(
              success: false,
              error: 'Delete requires a recordId',
            );
          }
          await supabase.from(entity).delete().eq('id', recordId);
          return const _OperationResult(success: true);

        default:
          return _OperationResult(
            success: false,
            error: 'Unknown operation: $operation',
          );
      }
    } on Exception catch (e) {
      return _OperationResult(success: false, error: e.toString());
    }
  }

  /// Syncs profiles from Supabase to the local cache.
  Future<void> _syncProfiles() async {
    final data = await supabase
        .from('profiles')
        .select('id, email, first_name, last_name, full_name, avatar_url, '
            'graduation_year, degree, major, current_company, '
            'current_position, location, bio, linkedin_url, website_url, '
            'is_verified, is_mentor, mentor_topics, mentor_status, '
            'department, skills, account_type, tenant_id, created_at, '
            'updated_at')
        .limit(100);

    if (data.isEmpty) return;

    await db.batch((b) {
      for (final row in data) {
        b.insert(
          db.profiles,
          ProfilesCompanion.insert(
            id: row['id'] as String,
            email: (row['email'] as String?) ?? '',
            firstName: Value(row['first_name'] as String?),
            lastName: Value(row['last_name'] as String?),
            fullName: Value(row['full_name'] as String?),
            avatarUrl: Value(row['avatar_url'] as String?),
            graduationYear: Value(row['graduation_year'] as int?),
            degree: Value(row['degree'] as String?),
            major: Value(row['major'] as String?),
            currentCompany: Value(row['current_company'] as String?),
            currentPosition: Value(row['current_position'] as String?),
            location: Value(row['location'] as String?),
            bio: Value(row['bio'] as String?),
            linkedinUrl: Value(row['linkedin_url'] as String?),
            websiteUrl: Value(row['website_url'] as String?),
            isVerified: Value(row['is_verified'] as bool? ?? false),
            isMentor: Value(row['is_mentor'] as bool? ?? false),
            mentorTopics: Value(row['mentor_topics'] as String?),
            mentorStatus: Value(row['mentor_status'] as String? ?? 'pending'),
            department: Value(row['department'] as String?),
            skills: Value(row['skills'] as String?),
            accountType: Value(row['account_type'] as String?),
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
            (old) => ProfilesCompanion(
              email: Value((row['email'] as String?) ?? ''),
              firstName: Value(row['first_name'] as String?),
              lastName: Value(row['last_name'] as String?),
              fullName: Value(row['full_name'] as String?),
              avatarUrl: Value(row['avatar_url'] as String?),
              updatedAt: Value(DateTime.now()),
            ),
          ),
        );
      }
    });
  }

  /// Syncs jobs from Supabase to the local cache.
  Future<void> _syncJobs() async {
    final data = await supabase
        .from('jobs')
        .select('id, title, company_name, location, description, '
            'requirements, salary_range, job_type, experience_level, '
            'application_url, contact_email, expires_at, posted_by, '
            'is_active, is_approved, approval_status, industry, '
            'education_required, tenant_id, deadline, created_at, '
            'updated_at')
        .eq('is_active', true)
        .limit(100);

    if (data.isEmpty) return;

    await db.batch((b) {
      for (final row in data) {
        b.insert(
          db.jobs,
          JobsCompanion.insert(
            id: row['id'] as String,
            title: row['title'] as String,
            companyName: Value(row['company_name'] as String?),
            location: (row['location'] as String?) ?? '',
            description: Value(row['description'] as String?),
            requirements: Value(row['requirements'] as String?),
            salaryRange: Value(row['salary_range'] as String?),
            jobType: Value(row['job_type'] as String? ?? 'full_time'),
            experienceLevel: Value(row['experience_level'] as String? ?? 'mid'),
            applicationUrl: Value(row['application_url'] as String?),
            contactEmail: Value(row['contact_email'] as String?),
            expiresAt: Value(
              row['expires_at'] != null
                  ? DateTime.parse(row['expires_at'] as String)
                  : null,
            ),
            postedBy: Value(row['posted_by'] as String?),
            isActive: Value(row['is_active'] as bool? ?? true),
            isApproved: Value(row['is_approved'] as bool? ?? false),
            approvalStatus:
                Value(row['approval_status'] as String? ?? 'pending'),
            industry: Value(row['industry'] as String?),
            educationRequired: Value(row['education_required'] as String?),
            tenantId: Value(row['tenant_id'] as String?),
            deadline: Value(
              row['deadline'] != null
                  ? DateTime.parse(row['deadline'] as String)
                  : null,
            ),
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
            (old) => JobsCompanion(
              title: Value(row['title'] as String),
              companyName: Value(row['company_name'] as String?),
              updatedAt: Value(DateTime.now()),
            ),
          ),
        );
      }
    });
  }

  /// Syncs events from Supabase to the local cache.
  Future<void> _syncEvents() async {
    final data = await supabase
        .from('events')
        .select('id, title, description, start_date, end_date, venue, '
            'is_virtual, virtual_link, category, event_type, '
            'is_featured, is_published, max_attendees, organizer_id, '
            'featured_image_url, tenant_id, created_at, updated_at')
        .eq('is_published', true)
        .limit(100);

    if (data.isEmpty) return;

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
            category: Value(row['category'] as String? ?? 'General'),
            eventType: Value(row['event_type'] as String? ?? 'networking'),
            isFeatured: Value(row['is_featured'] as bool? ?? false),
            isPublished: Value(row['is_published'] as bool? ?? true),
            maxAttendees: Value(row['max_attendees'] as int?),
            organizerId: Value(row['organizer_id'] as String?),
            featuredImageUrl: Value(row['featured_image_url'] as String?),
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
              updatedAt: Value(DateTime.now()),
            ),
          ),
        );
      }
    });
  }

  /// Syncs groups from Supabase to the local cache.
  Future<void> _syncGroups() async {
    final data = await supabase
        .from('groups')
        .select('id, name, description, created_by, is_private, '
            'group_avatar_url, is_approved, approval_status, tenant_id, '
            'created_at, updated_at')
        .eq('is_approved', true)
        .limit(100);

    if (data.isEmpty) return;

    await db.batch((b) {
      for (final row in data) {
        b.insert(
          db.groups,
          GroupsCompanion.insert(
            id: row['id'] as String,
            name: row['name'] as String,
            description: Value(row['description'] as String?),
            createdBy: Value(row['created_by'] as String?),
            isPrivate: Value(row['is_private'] as bool? ?? false),
            groupAvatarUrl: Value(row['group_avatar_url'] as String?),
            isApproved: Value(row['is_approved'] as bool? ?? true),
            approvalStatus:
                Value(row['approval_status'] as String? ?? 'approved'),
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
            (old) => GroupsCompanion(
              name: Value(row['name'] as String),
              description: Value(row['description'] as String?),
              updatedAt: Value(DateTime.now()),
            ),
          ),
        );
      }
    });
  }

  Map<String, dynamic> _decodePayload(String payload) {
    try {
      return jsonDecode(payload) as Map<String, dynamic>;
    } on Exception {
      return <String, dynamic>{};
    }
  }
}

/// Internal result of applying a single write operation.
class _OperationResult {
  const _OperationResult({
    required this.success,
    this.conflictDetected = false,
    this.serverPayload,
    this.error,
  });

  final bool success;
  final bool conflictDetected;
  final Map<String, dynamic>? serverPayload;
  final String? error;
}

/// Provides a singleton [SyncEngine].
final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
    syncQueueRepo: ref.read(syncQueueRepositoryProvider),
    conflictService: ref.read(conflictResolutionServiceProvider),
  );
});
