import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The singleton [SupabaseClient] initialized by [Supabase.initialize].
///
/// Keep this provider alive for the lifetime of the app so that the client
/// is not recreated on every watch.
final supabaseClientProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);
