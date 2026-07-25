import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/auth_provider.dart';
import 'core/auth/auth_state.dart';
import 'core/auth/session_manager.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/lock_screen.dart';
import 'l10n/generated/app_localizations.dart';

class ForgeCircleApp extends ConsumerStatefulWidget {
  const ForgeCircleApp({super.key});

  @override
  ConsumerState<ForgeCircleApp> createState() => _ForgeCircleAppState();
}

class _ForgeCircleAppState extends ConsumerState<ForgeCircleApp>
    with WidgetsBindingObserver {
  SessionActivityObserver? _activityObserver;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Initialize session manager after first build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sessionManagerProvider).initialize();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(sessionManagerProvider).onAppResumed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final authAsync = ref.watch(authStateProvider);
    final sessionManager = ref.watch(sessionManagerProvider);

    // Create the activity observer lazily, tied to the session manager.
    _activityObserver ??= SessionActivityObserver(sessionManager);

    return MaterialApp.router(
      title: 'ForgeCircle',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final content = authAsync.when(
          data: (state) {
            // Only show lock screen for authenticated users.
            if (state is AuthAuthenticated && sessionManager.isLocked) {
              return const LockScreen();
            }
            return child!;
          },
          loading: () => const Material(
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => Material(
            child: Center(child: Text('Authentication error: $error')),
          ),
        );

        // Wrap in Listener to track physical taps/drags as activity.
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => sessionManager.recordActivity(),
          child: content,
        );
      },
    );
  }
}
