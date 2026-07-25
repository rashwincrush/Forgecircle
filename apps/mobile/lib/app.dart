import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/auth_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class ForgeCircleApp extends ConsumerWidget {
  const ForgeCircleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final authAsync = ref.watch(authStateProvider);

    return MaterialApp.router(
      title: 'ForgeCircle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      routerConfig: router,
      builder: (context, child) => authAsync.when(
        data: (state) => child!,
        loading: () => const Material(
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, stackTrace) => Material(
          child: Center(child: Text('Authentication error: $error')),
        ),
      ),
    );
  }
}
