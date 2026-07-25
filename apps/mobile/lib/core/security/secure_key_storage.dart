import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Manages the SQLCipher database encryption key in the platform secure
/// enclave (Keystore on Android, Keychain on iOS).
///
/// On first launch a random 256-bit key is generated and persisted. On
/// subsequent launches the same key is retrieved so the database can be
/// decrypted. The key never leaves secure storage in plaintext (other than
/// the in-memory hand-off to the database connection).
class SecureKeyStorage {
  SecureKeyStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _dbKeyKey = 'forgecircle.db.key';

  /// Returns the database encryption key, creating one on first launch.
  ///
  /// The key is a 32-byte (256-bit) random value encoded as a hex string,
  /// which is the format SQLCipher's `PRAGMA key` expects for raw keys
  /// when prefixed with `x'...'`. Here we return the hex string and the
  /// database connection layer handles the PRAGMA formatting.
  Future<String> getOrCreateDatabaseKey() async {
    final existing = await _storage.read(key: _dbKeyKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    // Generate a 32-byte random key and encode as hex.
    final key = _generateRandomHexKey(32);
    await _storage.write(key: _dbKeyKey, value: key);
    return key;
  }

  /// Clears the stored database key. Intended for account-deletion /
  /// factory-reset flows — calling this renders the local database
  /// permanently unreadable.
  Future<void> deleteDatabaseKey() async {
    await _storage.delete(key: _dbKeyKey);
  }

  /// Generates `byteLength` random bytes and returns them as a lowercase
  /// hex string (no `0x` prefix).
  ///
  /// Uses `Random.secure()` (platform CSPRNG) — never a plain PRNG.
  String _generateRandomHexKey(int byteLength) =>
      generateRandomHexKey(byteLength);
}

/// Generates `byteLength` random bytes and returns them as a lowercase
/// hex string (no `0x` prefix).
///
/// Uses `Random.secure()` (platform CSPRNG) — never a plain PRNG.
/// Exposed as a top-level function so it can be unit-tested without
/// instantiating [SecureKeyStorage] (which requires platform channels).
String generateRandomHexKey(int byteLength) {
  final random = Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < byteLength; i++) {
    final byte = random.nextInt(256);
    buffer.write(byte.toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}
