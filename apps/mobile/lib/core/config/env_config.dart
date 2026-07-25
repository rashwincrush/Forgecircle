// ignore_for_file: do_not_use_environment

import 'flavors.dart';

const _defaultSupabaseUrl = 'https://sjksibkuxvduuuvakwqx.supabase.co';
const _defaultSentryDsn =
    'https://2aaea95378755b0d55ade910c042e47e@o4511796549582848.ingest.de.sentry.io/4511796574290000';

class EnvConfig {
  const EnvConfig._({
    required this.flavor,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.sentryDsn,
  });

  final Flavor flavor;
  final String supabaseUrl;
  final String supabaseAnonKey;
  final String sentryDsn;

  factory EnvConfig.fromEnvironment() {
    const flavorString = String.fromEnvironment(
      'FLAVOR',
      defaultValue: 'development',
    );
    const overrideUrl = String.fromEnvironment('SUPABASE_URL');
    const overrideKey = String.fromEnvironment('SUPABASE_ANON_KEY');
    const overrideSentryDsn = String.fromEnvironment('SENTRY_DSN');

    final flavor = Flavor.values.firstWhere(
      (f) => f.name == flavorString,
      orElse: () => Flavor.development,
    );

    return EnvConfig._(
      flavor: flavor,
      supabaseUrl: overrideUrl.isNotEmpty ? overrideUrl : _defaultSupabaseUrl,
      supabaseAnonKey: overrideKey.isNotEmpty ? overrideKey : '',
      sentryDsn:
          overrideSentryDsn.isNotEmpty ? overrideSentryDsn : _defaultSentryDsn,
    );
  }
}
