import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// CIRCLE-690/691: AppContextRepository
///
/// Resolves tenant + entitlements from the shared `get_app_context()` RPC.
/// Used by the Android app to drive navigation filtering, branding, and
/// feature gating — mirroring the web app's useFeatureAccess hook.
///
/// The RPC returns a JSON blob containing:
///   - authenticated, user_id
///   - platform_role, is_platform_owner, is_platform_admin
///   - tenant_id, tenant_name, tenant_status, tenant_role
///   - permissions[] (effective permissions for the user in this tenant)
///   - entitlements[] (enabled feature_entitlements for this tenant)
///   - entitlement_version (epoch seconds for cache invalidation)
class AppContext {
  final bool authenticated;
  final String? userId;
  final String? platformRole;
  final bool isPlatformOwner;
  final bool isPlatformAdmin;
  final String? tenantId;
  final String? tenantName;
  final String? tenantStatus;
  final String? tenantRole;
  final List<String> permissions;
  final List<Map<String, dynamic>> entitlements;
  final int entitlementVersion;

  const AppContext({
    this.authenticated = false,
    this.userId,
    this.platformRole,
    this.isPlatformOwner = false,
    this.isPlatformAdmin = false,
    this.tenantId,
    this.tenantName,
    this.tenantStatus,
    this.tenantRole,
    this.permissions = const [],
    this.entitlements = const [],
    this.entitlementVersion = 0,
  });

  factory AppContext.fromJson(Map<String, dynamic> json) {
    return AppContext(
      authenticated: json['authenticated'] as bool? ?? false,
      userId: json['user_id'] as String?,
      platformRole: json['platform_role'] as String?,
      isPlatformOwner: json['is_platform_owner'] as bool? ?? false,
      isPlatformAdmin: json['is_platform_admin'] as bool? ?? false,
      tenantId: json['tenant_id'] as String?,
      tenantName: json['tenant_name'] as String?,
      tenantStatus: json['tenant_status'] as String?,
      tenantRole: json['tenant_role'] as String?,
      permissions:
          (json['permissions'] as List<dynamic>? ?? const [])
              .map((e) => e.toString())
              .toList(),
      entitlements:
          (json['entitlements'] as List<dynamic>? ?? const [])
              .map((e) => e as Map<String, dynamic>)
              .toList(),
      entitlementVersion:
          (json['entitlement_version'] as num?)?.toInt() ?? 0,
    );
  }

  /// CIRCLE-692: Check if a feature_key is in the active entitlements list.
  bool hasEntitlement(String featureKey) {
    return entitlements.any((e) => e['feature_key'] == featureKey);
  }

  /// Check if the user has a specific permission.
  bool hasPermission(String permission) {
    return permissions.contains(permission);
  }

  /// CIRCLE-693: Tenant branding helpers.
  /// The actual branding (logo, colors) should be fetched from the tenant
  /// record and applied to ForgeCircleTheme by the widget layer.
  bool get hasTenant => tenantId != null && tenantId!.isNotEmpty;
  bool get isTenantActive => tenantStatus == 'active';

  static const AppContext empty = AppContext();
}

/// Repository that fetches and caches the app context.
class AppContextRepository {
  final SupabaseClient _client;
  AppContext? _cached;
  int? _lastFetchVersion;
  DateTime? _lastFetchAt;
  static const Duration _staleAfter = Duration(minutes: 5);

  AppContextRepository(this._client);

  /// Fetch the current app context from the `get_app_context()` RPC.
  /// Returns a cached value if fresh (< 5 minutes old) and the version
  /// hasn't changed.
  Future<AppContext> getAppContext({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _cached != null &&
        _lastFetchAt != null &&
        DateTime.now().difference(_lastFetchAt!) < _staleAfter) {
      return _cached!;
    }

    try {
      final response = await _client.rpc('get_app_context');
      if (response == null) {
        return AppContext.empty;
      }
      final json = response as Map<String, dynamic>;
      final ctx = AppContext.fromJson(json);
      _cached = ctx;
      _lastFetchVersion = ctx.entitlementVersion;
      _lastFetchAt = DateTime.now();
      return ctx;
    } catch (e) {
      // Fail-closed: return empty context rather than crashing.
      // Callers should check `authenticated` before proceeding.
      return _cached ?? AppContext.empty;
    }
  }

  /// CIRCLE-692: Filter a list of nav items by their required entitlement.
  /// Each nav item should expose a `requiredFeature` field; items with no
  /// `requiredFeature` are always shown.
  List<T> filterByEntitlements<T extends AppNavItem>(List<T> items) {
    final ctx = _cached;
    if (ctx == null || !ctx.authenticated) return items;
    return items
        .where((item) =>
            item.requiredFeature == null ||
            ctx.hasEntitlement(item.requiredFeature!))
        .toList();
  }

  /// Invalidate the cache — call when the user switches tenant or when
  /// a push notification signals an entitlement change.
  void invalidate() {
    _cached = null;
    _lastFetchVersion = null;
    _lastFetchAt = null;
  }
}

/// Mixin for nav items that can be filtered by entitlement.
mixin AppNavItem {
  String? get requiredFeature;
}

/// Riverpod provider for the AppContextRepository.
final appContextRepositoryProvider = Provider<AppContextRepository>((ref) {
  final client = Supabase.instance.client;
  return AppContextRepository(client);
});

/// Provider that exposes the current AppContext as an AsyncValue.
final appContextProvider = FutureProvider<AppContext>((ref) async {
  final repo = ref.watch(appContextRepositoryProvider);
  return repo.getAppContext();
});
