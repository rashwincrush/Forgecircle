import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/auth_provider.dart';
import 'core/auth/auth_state.dart';
import 'core/auth/session_manager.dart';
import 'core/notifications/push_notification_service.dart';
import 'core/router/app_router.dart';
import 'core/router/deep_link_service.dart';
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
  StreamSubscription<String>? _deepLinkSub;
  StreamSubscription<PushNotification>? _notificationTapSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Initialize session manager after first build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(sessionManagerProvider).initialize();
      _initializeDeepLinks();
      _initializePushNotifications();
    });
  }

  void _initializeDeepLinks() {
    final deepLinkService = ref.read(deepLinkServiceProvider);
    final router = ref.read(appRouterProvider);

    // Handle initial deep link (app opened from terminated).
    deepLinkService.initialize().then((initialLink) {
      if (initialLink != null && mounted) {
        deepLinkService.navigateTo(router, initialLink);
      }
    });

    // Listen for incoming deep links while app is running.
    _deepLinkSub = deepLinkService.deepLinks.listen((route) {
      if (mounted) {
        deepLinkService.navigateTo(router, route);
      }
    });
  }

  void _initializePushNotifications() {
    final pushService = ref.read(pushNotificationServiceProvider);
    final deepLinkService = ref.read(deepLinkServiceProvider);
    final router = ref.read(appRouterProvider);

    // Listen for notification taps and navigate to the deep link.
    _notificationTapSub = pushService.notificationTaps.listen((notification) {
      if (mounted && notification.deepLink != null) {
        deepLinkService.navigateTo(router, notification.deepLink!);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _deepLinkSub?.cancel();
    _notificationTapSub?.cancel();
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
