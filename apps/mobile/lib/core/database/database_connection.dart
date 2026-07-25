import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';

/// Returns a lazily-opened, encrypted [QueryExecutor] backed by a
/// file-based SQLCipher database.
///
/// Pass either [databaseKey] (a hex string already in hand) or
/// [keyResolver] (an async function that produces the key, e.g. reading
/// from `flutter_secure_storage`). The key is applied via `PRAGMA key`
/// as the first statement on the connection.
///
/// For tests, use `NativeDatabase.memory()` directly instead.
QueryExecutor openEncryptedConnection({
  String? databaseKey,
  Future<String> Function()? keyResolver,
  String fileName = 'forgecircle.db',
}) {
  assert(
    databaseKey != null || keyResolver != null,
    'Either databaseKey or keyResolver must be provided',
  );

  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, fileName));

    // Apply workarounds for older Android SQLite issues.
    await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();

    final key = databaseKey ?? await keyResolver!();

    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        // PRAGMA key must be the first statement on a SQLCipher connection.
        // Use the x'...' raw-key format so SQLCipher interprets the hex
        // string as a 256-bit raw key rather than a passphrase.
        rawDb.execute("PRAGMA key = \"x'${_sanitizeHex(key)}'\";");
      },
    );
  });
}

/// Returns a lazily-opened, unencrypted [QueryExecutor] backed by a
/// file-based SQLite database.
///
/// Intended for development/debug builds where encryption is disabled.
/// Production builds should use [openEncryptedConnection].
QueryExecutor openUnencryptedConnection({String fileName = 'forgecircle.db'}) {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, fileName));
    return NativeDatabase.createInBackground(file);
  });
}

/// Strips any `0x` prefix and whitespace, and lower-cases the hex string
/// so it is safe to embed in the PRAGMA key statement.
String _sanitizeHex(String hex) {
  var cleaned = hex.trim().toLowerCase();
  if (cleaned.startsWith('0x')) {
    cleaned = cleaned.substring(2);
  }
  return cleaned;
}
