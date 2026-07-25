// ignore_for_file: do_not_use_environment

import 'flavors.dart';

const _defaultSupabaseUrl = 'https://sjksibkuxvduuuvakwqx.supabase.co';

class EnvConfig {
  const EnvConfig._({
    required this.flavor,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
  });

  final Flavor flavor;
  final String supabaseUrl;
  final String supabaseAnonKey;

  factory EnvConfig.fromEnvironment() {
    const flavorString = String.fromEnvironment(
      'FLAVOR',
      defaultValue: 'development',
    );
    const overrideUrl = String.fromEnvironment('SUPABASE_URL');
    const overrideKey = String.fromEnvironment('SUPABASE_ANON_KEY');

    final flavor = Flavor.values.firstWhere(
      (f) => f.name == flavorString,
      orElse: () => Flavor.development,
    );

    return EnvConfig._(
      flavor: flavor,
      supabaseUrl: overrideUrl.isNotEmpty ? overrideUrl : _defaultSupabaseUrl,
      supabaseAnonKey: overrideKey.isNotEmpty ? overrideKey : '',
    );
  }
}
