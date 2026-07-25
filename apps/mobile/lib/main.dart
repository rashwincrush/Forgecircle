import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'core/sync/background_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = EnvConfig.fromEnvironment();

  // Initialize Sentry before anything else so it can capture
  // errors during Supabase init and background sync setup.
  await Sentry.init(
    (options) => options
      ..dsn = config.sentryDsn
      // Send app version, environment, and release for triage
      ..environment = config.flavor.name
      // PII: only send user id (set after login), never email/phone
      ..sendDefaultPii = false
      // Sample 5% of performance traces (free plan: 5M spans/mo)
      ..tracesSampleRate = 0.05,
    appRunner: () async {
      await Supabase.initialize(
        url: config.supabaseUrl,
        publishableKey: config.supabaseAnonKey,
      );

      // Initialize background sync (Workmanager) and register the
      // periodic sync task (every 15 min when network is connected).
      final backgroundSync = BackgroundSyncService();
      await backgroundSync.initialize();
      await backgroundSync.registerPeriodicSync();

      runApp(const ProviderScope(child: ForgeCircleApp()));
    },
  );
}
