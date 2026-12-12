/// Konfigurasi aplikasi.
class AppConfig {
  AppConfig._();

  /// Basis URL backend produksi yang ditemukan pada aplikasi Android asli.
  static const String baseUrl = 'https://api.nusamed.co.id/rest';

  /// Header yang dipakai aplikasi asli untuk autentikasi kredensial.
  static const String headerName = 'x-name';
  static const String headerPassword = 'x-password';

  /// Versi aplikasi yang ditampilkan pada halaman profil.
  static const String appVersion = '1.3.0 (iOS)';

  /// Mode demo tidak pernah mengirim permintaan jaringan.
  static const String demoModeKey = 'demo_mode';
}
