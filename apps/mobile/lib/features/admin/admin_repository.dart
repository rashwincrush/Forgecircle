import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/network/supabase_provider.dart';

/// Repository for admin operations.
///
/// Fetches the admin worklist (pending profile approvals) directly
/// from Supabase via RPC.
class AdminRepository {
  AdminRepository({required this.supabase});

  final SupabaseClient supabase;

  /// Fetches pending profile approvals from the admin worklist.
  Future<List<Map<String, dynamic>>> fetchWorklist({int limit = 50}) async {
    try {
      final data = await supabase
          .from('profiles')
          .select('id, email, full_name, first_name, last_name, role, approval_status, created_at')
          .eq('approval_status', 'pending')
          .order('created_at', ascending: false)
          .limit(limit);
      return (data as List).cast<Map<String, dynamic>>();
    } on Exception {
      return [];
    }
  }

  /// Approves a profile via RPC.
  Future<bool> approveProfile(String profileId, {String? notes}) async {
    try {
      await supabase.rpc('admin_update_profile_approval', params: {
        'p_profile_id': profileId,
        'p_decision': 'approved',
        'p_notes': notes,
      });
      return true;
    } on Exception {
      return false;
    }
  }

  /// Rejects a profile via RPC.
  Future<bool> rejectProfile(String profileId, {String? notes}) async {
    try {
      await supabase.rpc('admin_update_profile_approval', params: {
        'p_profile_id': profileId,
        'p_decision': 'rejected',
        'p_notes': notes,
      });
      return true;
    } on Exception {
      return false;
    }
  }

  /// Fetches total user count.
  Future<int> fetchTotalUsers() async {
    try {
      final data = await supabase
          .from('profiles')
          .select('id');
      return (data as List).length;
    } on Exception {
      return 0;
    }
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(supabase: ref.read(supabaseClientProvider));
});
