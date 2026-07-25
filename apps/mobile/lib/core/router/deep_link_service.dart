import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Service for handling deep links (Universal Links on iOS, App Links
/// on Android).
///
/// Responsibilities:
/// - Parse incoming deep link URIs into app routes
/// - Stream incoming deep links for the router to handle
/// - Handle the initial deep link (app opened from terminated)
/// - Validate deep link hosts and paths
class DeepLinkService {
  DeepLinkService({required this.appLinks});

  final AppLinks appLinks;

  final StreamController<String> _linkController =
      StreamController<String>.broadcast();

  /// Stream of deep link routes (e.g. '/jobs/j1').
  Stream<String> get deepLinks => _linkController.stream;

  bool _isListening = false;
  StreamSubscription<Uri>? _subscription;

  /// The list of valid hosts for deep links.
  ///
  /// Deep links from other hosts are ignored.
  static const List<String> validHosts = [
    'forgecircle.com',
    'www.forgecircle.com',
    'app.forgecircle.com',
    'm.forgecircle.com',
  ];

  /// The 10 route patterns supported by deep links.
  static const List<String> supportedPatterns = [
    '/dashboard',
    '/directory',
    '/directory/:id',
    '/jobs',
    '/jobs/:id',
    '/events',
    '/events/:id',
    '/groups',
    '/groups/:id',
    '/messages',
    '/messages/:id',
    '/profile',
    '/profile/edit',
    '/settings',
    '/notifications',
  ];

  /// Initializes the deep link service and starts listening for
  /// incoming links.
  ///
  /// Returns the initial deep link (if the app was opened from a
  /// link), or null if the app was opened normally.
  Future<String?> initialize() async {
    // 1. Check for initial link (app opened from terminated).
    String? initialLink;
    try {
      final uri = await appLinks.getInitialLink();
      if (uri != null) {
        initialLink = _parseUri(uri);
      }
    } on Object catch (_) {
      // Ignore errors — the app can still open normally.
    }

    // 2. Start listening for incoming links.
    try {
      _startListening();
    } on Object catch (_) {
      // Ignore errors — listening will be retried on next init.
    }

    return initialLink;
  }

  /// Starts listening for incoming deep links.
  void _startListening() {
    if (_isListening) return;

    _subscription = appLinks.uriLinkStream.listen(
      (uri) {
        final route = _parseUri(uri);
        if (route != null) {
          _linkController.add(route);
        }
      },
      onError: (error) {
        // Ignore errors — don't crash the app on a bad deep link.
      },
    );

    _isListening = true;
  }

  /// Parses a deep link URI into an app route.
  ///
  /// Returns null if the host is not valid or the path is not
  /// supported.
  String? _parseUri(Uri uri) {
    // Validate host.
    if (!validHosts.contains(uri.host)) {
      return null;
    }

    final path = uri.path;
    if (path.isEmpty || path == '/') {
      return '/dashboard';
    }

    // Validate path against supported patterns.
    if (!_isSupportedPath(path)) {
      return null;
    }

    // Preserve query parameters.
    if (uri.queryParameters.isNotEmpty) {
      return '$path?${uri.query}';
    }

    return path;
  }

  /// Returns true if the given path matches one of the supported
  /// deep link patterns.
  bool _isSupportedPath(String path) {
    final segments = path.split('/').where((s) => s.isNotEmpty).toList();

    for (final pattern in supportedPatterns) {
      final patternSegments =
          pattern.split('/').where((s) => s.isNotEmpty).toList();

      if (segments.length != patternSegments.length) continue;

      var matches = true;
      for (var i = 0; i < segments.length; i++) {
        if (patternSegments[i].startsWith(':')) continue;
        if (segments[i] != patternSegments[i]) {
          matches = false;
          break;
        }
      }

      if (matches) return true;
    }

    return false;
  }

  /// Navigates to the given route using the provided [GoRouter].
  void navigateTo(GoRouter router, String route) {
    if (route.contains('?')) {
      final parts = route.split('?');
      final path = parts[0];
      final query = parts[1];
      final params = Uri.splitQueryString(query);
      router.go(path, extra: params);
    } else {
      router.go(route);
    }
  }

  /// Disposes the service and stops listening.
  Future<void> dispose() async {
    try {
      await _subscription?.cancel();
    } on Object catch (_) {
      // Ignore errors during cleanup.
    }
    await _linkController.close();
    _isListening = false;
  }
}

/// Provides a singleton [DeepLinkService].
final deepLinkServiceProvider = Provider<DeepLinkService>((ref) {
  return DeepLinkService(appLinks: AppLinks());
});
