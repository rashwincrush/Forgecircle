/// OAuth deep-link configuration for ForgeCircle mobile.
///
/// The redirect URL is the deep-link that Supabase sends the user back
/// to after a successful OAuth flow (Google / Apple). It must be:
///
/// 1. Registered in the Supabase dashboard under
///    Authentication > URL Configuration > Redirect URLs.
/// 2. Registered as a deep-link in the native platform config:
///    - Android: `apps/mobile/android/app/src/main/AndroidManifest.xml`
///      (intent-filter with `android:scheme` + `android:host`)
///    - iOS: `apps/mobile/ios/Runner/Info.plist`
///      (CFBundleURLSchemes)
///
/// The scheme `io.supabase.flutter` is the Supabase Flutter SDK default
/// and is widely used in Supabase + Flutter OAuth tutorials.
abstract final class OAuthConfig {
  /// The OAuth redirect deep-link URL.
  ///
  /// Format: `<scheme>://<host>`. The Supabase SDK appends auth tokens
  /// as query parameters when redirecting back to the app.
  static const String redirectUrl = 'io.supabase.flutter://login-callback/';

  /// Provider identifiers used in UI labels and analytics.
  static const String googleProvider = 'google';
  static const String appleProvider = 'apple';
}
