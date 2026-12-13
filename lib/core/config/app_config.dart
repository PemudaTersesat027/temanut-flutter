/// Application-wide configuration.
///
/// The API origin can be overridden at build time:
/// `flutter run --dart-define=API_BASE_URL=https://example.test`
class AppConfig {
  const AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.erickalaziz.biz.id',
  );

  static const String deviceName = 'Teman UT Android';

  static const String appName = 'TemanUT';
  static const String tagline = 'Teman Dalam Segala Tugas';

  /// Validates the configured origin and strips trailing slashes.
  static String get resolvedApiBaseUrl {
    final value = apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(value);

    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      throw StateError('Konfigurasi alamat server tidak valid.');
    }

    if (uri.path.isNotEmpty && uri.path != '/') {
      throw StateError('Alamat server harus berupa origin tanpa path.');
    }

    return '${uri.scheme}://${uri.host}'
        '${uri.hasPort ? ':${uri.port}' : ''}';
  }
}
