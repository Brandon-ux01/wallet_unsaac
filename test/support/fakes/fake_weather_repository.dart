import 'package:wallet_unsaac/features/weather/domain/entities/weather_snapshot.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Doble de prueba de [WeatherRepository].
///
/// Vive solo en `test/`: devuelve una lectura estable de Cusco para que la
/// interfaz y el panel se prueben sin depender de la red. La aplicación usa
/// siempre `HttpWeatherRepository` (Open-Meteo).
class FakeWeatherRepository implements WeatherRepository {
  const FakeWeatherRepository({
    this.snapshot = _sample,
    this.latency = const Duration(milliseconds: 200),
  });

  final WeatherSnapshot snapshot;
  final Duration latency;

  @override
  Future<WeatherSnapshot> fetchCurrent() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return snapshot;
  }

  static const WeatherSnapshot _sample = WeatherSnapshot(
    location: 'Cusco',
    temperatureC: 17.4,
    windKmh: 9.6,
    weatherCode: 2,
    description: 'Parcialmente nublado',
  );
}
