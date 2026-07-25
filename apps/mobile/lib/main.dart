import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'core/sync/background_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = EnvConfig.fromEnvironment();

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
}
