import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';

/// Provides the app-wide [GoRouter] with auth-based redirect logic.
///
/// - When the auth state is [AuthLoading], the user stays on the current
///   route (the app-level builder shows a loading overlay).
/// - When [AuthUnauthenticated], any route except /login and /signup
///   redirects to /login.
/// - When [AuthAuthenticated], /login and /signup redirect to /dashboard.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authStateProvider);

  final authState = authAsync.maybeWhen(
    data: (state) => state,
    orElse: () => const AuthLoading(),
  );

  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isAuthRoute = location == '/login' || location == '/signup';

      // ignore: dead_code
      switch (authState) {
        case AuthLoading():
          // Don't redirect while auth state is resolving.
          return null;
        case AuthUnauthenticated():
          return isAuthRoute ? null : '/login';
        case AuthAuthenticated():
          return isAuthRoute ? '/dashboard' : null;
        case AuthError():
          return isAuthRoute ? null : '/login';
        case AuthInitial():
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardScreen(),
      ),
    ],
  );
});
