/// Configuración de ejecución de Wallet UNSAAC.
///
/// La aplicación no tiene modo demo ni datos ficticios: siempre trabaja contra
/// Firebase (Authentication, Cloud Firestore y Cloud Storage). Lo único
/// configurable en tiempo de compilación es el servicio del clima, que se
/// inyecta con `--dart-define`:
///
/// ```bash
/// flutter run --dart-define=OPEN_METEO_BASE_URL=https://api.open-meteo.com
/// ```
abstract final class AppConfig {
  /// URL base de Open-Meteo. Se puede cambiar para pruebas o proxies.
  static const String openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );

  /// Tiempo máximo de espera de la API del clima, en segundos.
  static const int weatherTimeoutSeconds = int.fromEnvironment(
    'WEATHER_TIMEOUT_SECONDS',
    defaultValue: 8,
  );

  static const Duration weatherTimeout = Duration(
    seconds: weatherTimeoutSeconds,
  );
}
