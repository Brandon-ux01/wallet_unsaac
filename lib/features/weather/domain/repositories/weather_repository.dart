import 'package:wallet_unsaac/features/weather/domain/entities/weather_snapshot.dart';

/// Contrato del servicio del clima.
///
/// La presentación depende de esta interfaz, no de `http` ni de Open-Meteo.
/// La aplicación usa `HttpWeatherRepository` (API real de Open-Meteo); las
/// pruebas inyectan su propio doble.
abstract interface class WeatherRepository {
  /// Obtiene la lectura actual. Lanza una [WeatherException] si falla.
  Future<WeatherSnapshot> fetchCurrent();
}
