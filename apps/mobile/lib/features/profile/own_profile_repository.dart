import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forgecircle_mobile/features/directory/profile_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_provider.dart';
import '../../core/network/supabase_provider.dart';

/// Repository for the authenticated user's own profile.
///
/// Reads and writes the user's own profile from the local Drift cache
/// and Supabase. Unlike [ProfileRepository] (which is read-only and
/// browses all profiles), this repository is scoped to the current
/// user and supports editing.
class OwnProfileRepository {
  OwnProfileRepository({required this.db, required this.supabase});

  final AppDatabase db;
  final SupabaseClient supabase;

  /// Returns the current user's ID from the Supabase auth session.
  String? get currentUserId => supabase.auth.currentUser?.id;

  /// Returns the current user's email from the Supabase auth session.
  String? get currentUserEmail => supabase.auth.currentUser?.email;

  /// Fetches the current user's profile from the local cache.
  Future<Profile?> fetchOwnProfile() async {
    final userId = currentUserId;
    if (userId == null) return null;

    final query = db.select(db.profiles)
      ..where((u) => u.id.equals(userId) & u.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  /// Fetches the current user's profile from Supabase and upserts
  /// it into the local Drift cache. Returns the profile, or null if
  /// the user is not authenticated.
  Future<Profile?> syncOwnProfile() async {
    final userId = currentUserId;
    if (userId == null) return null;

    try {
      final data = await supabase
          .from('profiles')
          .select('id, email, first_name, last_name, full_name, avatar_url, '
              'graduation_year, degree, major, current_company, '
              'current_position, location, bio, linkedin_url, website_url, '
              'is_verified, is_mentor, mentor_topics, mentor_status, '
              'department, skills, account_type, tenant_id, created_at, '
              'updated_at')
          .eq('id', userId)
          .maybeSingle();

      if (data == null) return null;

      await db.into(db.profiles).insert(
            ProfilesCompanion.insert(
              id: data['id'] as String,
              email: (data['email'] as String?) ?? currentUserEmail ?? '',
              firstName: Value(data['first_name'] as String?),
              lastName: Value(data['last_name'] as String?),
              fullName: Value(data['full_name'] as String?),
              avatarUrl: Value(data['avatar_url'] as String?),
              graduationYear: Value(data['graduation_year'] as int?),
              degree: Value(data['degree'] as String?),
              major: Value(data['major'] as String?),
              currentCompany: Value(data['current_company'] as String?),
              currentPosition: Value(data['current_position'] as String?),
              location: Value(data['location'] as String?),
              bio: Value(data['bio'] as String?),
              linkedinUrl: Value(data['linkedin_url'] as String?),
              websiteUrl: Value(data['website_url'] as String?),
              isVerified: Value(data['is_verified'] as bool? ?? false),
              isMentor: Value(data['is_mentor'] as bool? ?? false),
              mentorTopics: Value(data['mentor_topics'] as String?),
              mentorStatus:
                  Value(data['mentor_status'] as String? ?? 'pending'),
              department: Value(data['department'] as String?),
              skills: Value(data['skills'] as String?),
              accountType: Value(data['account_type'] as String?),
              tenantId: Value(data['tenant_id'] as String?),
              createdAt: Value(
                data['created_at'] != null
                    ? DateTime.parse(data['created_at'] as String)
                    : null,
              ),
              updatedAt: Value(
                data['updated_at'] != null
                    ? DateTime.parse(data['updated_at'] as String)
                    : null,
              ),
            ),
            onConflict: DoUpdate(
              (old) => ProfilesCompanion(
                email:
                    Value((data['email'] as String?) ?? currentUserEmail ?? ''),
                firstName: Value(data['first_name'] as String?),
                lastName: Value(data['last_name'] as String?),
                fullName: Value(data['full_name'] as String?),
                avatarUrl: Value(data['avatar_url'] as String?),
                graduationYear: Value(data['graduation_year'] as int?),
                degree: Value(data['degree'] as String?),
                major: Value(data['major'] as String?),
                currentCompany: Value(data['current_company'] as String?),
                currentPosition: Value(data['current_position'] as String?),
                location: Value(data['location'] as String?),
                bio: Value(data['bio'] as String?),
                linkedinUrl: Value(data['linkedin_url'] as String?),
                websiteUrl: Value(data['website_url'] as String?),
                isVerified: Value(data['is_verified'] as bool? ?? false),
                isMentor: Value(data['is_mentor'] as bool? ?? false),
                mentorTopics: Value(data['mentor_topics'] as String?),
                mentorStatus:
                    Value(data['mentor_status'] as String? ?? 'pending'),
                department: Value(data['department'] as String?),
                skills: Value(data['skills'] as String?),
                accountType: Value(data['account_type'] as String?),
                updatedAt: Value(DateTime.now()),
              ),
            ),
          );

      return fetchOwnProfile();
    } on Exception {
      return null;
    }
  }

  /// Updates the current user's profile in Supabase and the local cache.
  ///
  /// Only the provided fields are updated. Returns the updated profile,
  /// or null if the update failed.
  Future<Profile?> updateOwnProfile({
    String? firstName,
    String? lastName,
    String? fullName,
    String? avatarUrl,
    int? graduationYear,
    String? degree,
    String? major,
    String? currentCompany,
    String? currentPosition,
    String? location,
    String? bio,
    String? linkedinUrl,
    String? websiteUrl,
    bool? isMentor,
    String? mentorTopics,
    String? mentorStatus,
    String? department,
    String? skills,
  }) async {
    final userId = currentUserId;
    if (userId == null) return null;

    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (firstName != null) updates['first_name'] = firstName;
    if (lastName != null) updates['last_name'] = lastName;
    if (fullName != null) updates['full_name'] = fullName;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
    if (graduationYear != null) updates['graduation_year'] = graduationYear;
    if (degree != null) updates['degree'] = degree;
    if (major != null) updates['major'] = major;
    if (currentCompany != null) updates['current_company'] = currentCompany;
    if (currentPosition != null) updates['current_position'] = currentPosition;
    if (location != null) updates['location'] = location;
    if (bio != null) updates['bio'] = bio;
    if (linkedinUrl != null) updates['linkedin_url'] = linkedinUrl;
    if (websiteUrl != null) updates['website_url'] = websiteUrl;
    if (isMentor != null) updates['is_mentor'] = isMentor;
    if (mentorTopics != null) updates['mentor_topics'] = mentorTopics;
    if (mentorStatus != null) updates['mentor_status'] = mentorStatus;
    if (department != null) updates['department'] = department;
    if (skills != null) updates['skills'] = skills;

    try {
      await supabase.from('profiles').update(updates).eq('id', userId);

      // Update local cache.
      final companion = ProfilesCompanion(
        firstName: Value(firstName),
        lastName: Value(lastName),
        fullName: Value(fullName),
        avatarUrl: Value(avatarUrl),
        graduationYear: Value(graduationYear),
        degree: Value(degree),
        major: Value(major),
        currentCompany: Value(currentCompany),
        currentPosition: Value(currentPosition),
        location: Value(location),
        bio: Value(bio),
        linkedinUrl: Value(linkedinUrl),
        websiteUrl: Value(websiteUrl),
        isMentor: isMentor != null ? Value(isMentor) : const Value.absent(),
        mentorTopics: Value(mentorTopics),
        mentorStatus:
            mentorStatus != null ? Value(mentorStatus) : const Value.absent(),
        department: Value(department),
        skills: Value(skills),
        updatedAt: Value(DateTime.now()),
      );
      await (db.update(db.profiles)..where((u) => u.id.equals(userId)))
          .write(companion);

      return fetchOwnProfile();
    } on Exception {
      return null;
    }
  }

  /// Uploads a profile photo to Supabase Storage and returns the
  /// public URL. Returns null if the upload fails.
  Future<String?> uploadAvatar({
    required String filePath,
    required String fileName,
  }) async {
    final userId = currentUserId;
    if (userId == null) return null;

    try {
      final storagePath = 'avatars/$userId/$fileName';
      await supabase.storage.from('profiles').upload(
            storagePath,
            File(filePath),
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/*',
            ),
          );

      final publicUrl =
          supabase.storage.from('profiles').getPublicUrl(storagePath);

      // Update the profile with the new avatar URL.
      await updateOwnProfile(avatarUrl: publicUrl);

      return publicUrl;
    } on Exception {
      return null;
    }
  }
}

/// Provides a singleton [OwnProfileRepository].
final ownProfileRepositoryProvider = Provider<OwnProfileRepository>((ref) {
  return OwnProfileRepository(
    db: ref.read(databaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});

/// Provides an [OwnProfileRepository] backed by an in-memory database
/// for testing.
final testOwnProfileRepositoryProvider = Provider<OwnProfileRepository>((ref) {
  return OwnProfileRepository(
    db: ref.read(testDatabaseProvider),
    supabase: ref.read(supabaseClientProvider),
  );
});
