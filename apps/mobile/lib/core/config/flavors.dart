enum Flavor {
  development,
  staging,
  production;

  bool get isProduction => this == Flavor.production;
  bool get isStaging => this == Flavor.staging;
  bool get isDevelopment => this == Flavor.development;
}
