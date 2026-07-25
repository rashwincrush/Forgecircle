import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../security/secure_key_storage.dart';
import 'app_database.dart';
import 'database_connection.dart';

/// Provides a singleton [SecureKeyStorage] for managing the SQLCipher
/// database encryption key in the platform secure enclave.
final secureKeyStorageProvider = Provider<SecureKeyStorage>((ref) {
  return SecureKeyStorage();
});

/// Provides a singleton [AppDatabase] instance for the app lifetime.
///
/// The database is opened lazily on first access using an encrypted
/// SQLCipher connection. The encryption key is retrieved (or generated
/// on first launch) from `secureKeyStorageProvider` via a lazy resolver
/// inside the `LazyDatabase` — so the provider itself stays synchronous
/// and consumers don't need to await anything.
///
/// In tests, override this provider with an in-memory instance:
///
/// ```dart
/// overrideForTestingProvider(
///   databaseProvider,
///   AppDatabase.forTesting(NativeDatabase.memory()),
/// );
/// ```
final databaseProvider = Provider<AppDatabase>((ref) {
  final keyStorage = ref.read(secureKeyStorageProvider);
  final db = AppDatabase(
    openEncryptedConnection(
      keyResolver: keyStorage.getOrCreateDatabaseKey,
    ),
  );
  ref.onDispose(db.close);
  return db;
});

/// Convenience provider for an in-memory [AppDatabase] intended for tests.
/// Uses an unencrypted in-memory database (no SQLCipher key needed).
final testDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  ref.onDispose(db.close);
  return db;
});
