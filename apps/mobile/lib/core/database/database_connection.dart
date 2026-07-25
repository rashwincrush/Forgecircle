import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';

/// Returns a lazily-opened [QueryExecutor] backed by a file-based SQLite
/// database.
///
/// This implementation uses the standard `sqlite3_flutter_libs` bundled
/// SQLite. When CIRCLE-370 lands `sqlcipher_flutter_libs`, swap the
/// `openConnection` call in `AppDatabase` to use `openEncryptedConnection`
/// instead — the rest of the database layer stays unchanged.
///
/// `openEncryptedConnection` is provided here as a ready-to-use hook that
/// accepts a database key (typically retrieved from `flutter_secure_storage`).
/// It is intentionally unused until the SQLCipher dependency is added so the
/// project continues to build with the current dependency set.
QueryExecutor openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'forgecircle.db'));
    return NativeDatabase.createInBackground(file);
  });
}

/// Returns a lazily-opened, encrypted SQLCipher [QueryExecutor].
///
/// **Not active yet** — requires `sqlcipher_flutter_libs` (CIRCLE-370).
/// Once that dependency is added, call this instead of [openConnection],
/// passing the encryption key from `flutter_secure_storage`.
QueryExecutor openEncryptedConnection({
  required String databaseKey,
  String fileName = 'forgecircle.db',
}) {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, fileName));

    // Apply workarounds for older Android SQLite issues.
    await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();

    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        // PRAGMA key must be the first statement on a SQLCipher connection.
        rawDb.execute("PRAGMA key = '${_escapeKey(databaseKey)}';");
      },
    );
  });
}

String _escapeKey(String key) {
  // Escape single quotes for safe embedding in the PRAGMA key statement.
  return key.replaceAll("'", "''");
}
