// Flutter define automáticamente FLUTTER_APP_FLAVOR al correr con --flavor.
const String appFlavor = String.fromEnvironment(
  'FLUTTER_APP_FLAVOR',
  defaultValue: 'dev',
);

enum Flavor {
  dev,
  staging,
  prod,
}

class F {
  static late final Flavor appFlavor;

  static String get name => appFlavor.name;

  static String get title {
    switch (appFlavor) {
      case Flavor.dev:
        return 'TaxiVip Driver Dev';
      case Flavor.staging:
        return 'TaxiVip Driver Staging';
      case Flavor.prod:
        return 'TaxiVip Driver';
    }
  }
}
