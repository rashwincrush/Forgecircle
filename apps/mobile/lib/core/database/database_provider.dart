import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Provides a singleton [AppDatabase] instance for the app lifetime.
///
/// The database is opened lazily on first access. In tests, override this
/// provider with an in-memory instance:
///
/// ```dart
/// overrideForTestingProvider(
///   databaseProvider,
///   AppDatabase.forTesting(NativeDatabase.memory()),
/// );
/// ```
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Convenience provider for an in-memory [AppDatabase] intended for tests.
final testDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  ref.onDispose(db.close);
  return db;
});
