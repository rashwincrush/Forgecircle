// TenantLanguagePackService — Fetches and caches tenant-specific language
// packs from Supabase via the `get_tenant_language_pack` RPC (CIRCLE-574).
//
// The Flutter app uses Flutter's gen-l10n with typed getters (compile-time
// ARB code generation). This service provides a complementary string-keyed
// lookup (`tr`) that overlays tenant-specific overrides on top of the
// generated ARB translations.
//
// Usage:
//   final pack = ref.read(tenantLanguagePackServiceProvider);
//   await pack.load(locale: 'en');
//   final label = pack.tr('common.save'); // returns tenant override or null
//
// Fallback chain:
//   1. Tenant language pack (from Supabase RPC, deep-merged with overrides)
//   2. null (caller should fall back to AppLocalizations typed getter)
//
// The service caches packs in memory and refreshes them when the locale
// changes. If the RPC fails, the cache is left empty and callers fall back
// to the ARB-generated translations.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../network/supabase_provider.dart';

/// In-memory cache of a single locale's language pack.
@immutable
class LanguagePack {
  const LanguagePack({required this.locale, required this.translations});

  /// The locale code (e.g. 'en', 'hi', 'ar').
  final String locale;

  /// The translation map (nested objects flattened to dot-notation keys).
  final Map<String, String> translations;

  /// Look up a dot-notation key (e.g. 'common.save').
  /// Returns null if the key is not present.
  String? tr(String key) => translations[key];

  static const empty = LanguagePack(locale: 'en', translations: {});
}

/// Fetches and caches tenant-specific language packs from Supabase.
class TenantLanguagePackService {
  TenantLanguagePackService(this._supabase);

  final SupabaseClient _supabase;

  /// In-memory cache keyed by locale code.
  final Map<String, LanguagePack> _cache = {};

  /// Fetch and cache the tenant language pack for [locale].
  ///
  /// Returns the cached [LanguagePack]. If the RPC fails, returns an empty
  /// pack for the locale (callers fall back to ARB translations).
  Future<LanguagePack> load({required String locale}) async {
    // Return cached pack if available
    if (_cache.containsKey(locale)) {
      return _cache[locale]!;
    }

    try {
      final response = await _supabase.rpc(
        'get_tenant_language_pack',
        params: {'p_locale': locale},
      );

      if (response == null) {
        _cache[locale] = LanguagePack.empty;
        return LanguagePack.empty;
      }

      // The RPC returns a JSON object (Map<String, dynamic>) with nested
      // translation sections. Flatten it to dot-notation keys.
      final flattened = <String, String>{};
      _flatten(response, '', flattened);

      final pack = LanguagePack(locale: locale, translations: flattened);
      _cache[locale] = pack;
      return pack;
    } on PostgrestException catch (e) {
      debugPrint('TenantLanguagePackService: RPC failed for $locale: $e');
      _cache[locale] = LanguagePack.empty;
      return LanguagePack.empty;
    } on Exception catch (e) {
      debugPrint('TenantLanguagePackService: unexpected error for $locale: $e');
      _cache[locale] = LanguagePack.empty;
      return LanguagePack.empty;
    }
  }

  /// Get the cached pack for [locale], or null if not loaded.
  LanguagePack? get(String locale) => _cache[locale];

  /// Invalidate the cache for [locale] (or all locales if null).
  void invalidate([String? locale]) {
    if (locale == null) {
      _cache.clear();
    } else {
      _cache.remove(locale);
    }
  }

  /// Look up a translation key for [locale].
  /// Returns null if the pack is not loaded or the key is missing.
  String? tr(String locale, String key) {
    final pack = _cache[locale];
    if (pack == null) return null;
    return pack.tr(key);
  }

  /// Recursively flatten a nested map to dot-notation keys.
  void _flatten(dynamic node, String prefix, Map<String, String> out) {
    if (node is Map) {
      node.forEach((key, value) {
        final fullKey = prefix.isEmpty ? '$key' : '$prefix.$key';
        _flatten(value, fullKey, out);
      });
    } else if (node is String) {
      out[prefix] = node;
    } else if (node != null) {
      // Non-string leaf (number, bool) — coerce to string
      out[prefix] = node.toString();
    }
  }
}

/// Riverpod provider for [TenantLanguagePackService].
final tenantLanguagePackServiceProvider = Provider<TenantLanguagePackService>(
  (ref) {
    final supabase = ref.watch(supabaseClientProvider);
    final service = TenantLanguagePackService(supabase);
    ref.onDispose(service.invalidate);
    return service;
  },
);
