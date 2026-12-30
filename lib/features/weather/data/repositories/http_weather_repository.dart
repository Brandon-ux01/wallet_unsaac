import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/features/weather/domain/entities/weather_snapshot.dart';
import 'package:wallet_unsaac/features/weather/domain/errors/weather_exception.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Cliente HTTP de Open-Meteo.
///
/// Endpoint usado (no requiere API key):
/// `GET /v1/forecast?latitude=-13.5318&longitude=-71.9675&current=temperature_2m,wind_speed_10m,weather_code&timezone=America/Lima`
///
/// El cliente se inyecta por constructor para poder probar con `MockClient`.
class HttpWeatherRepository implements WeatherRepository {
  HttpWeatherRepository({
    http.Client? client,
    String baseUrl = 'https://api.open-meteo.com',
    Duration timeout = const Duration(seconds: 8),
    double latitude = -13.5318,
    double longitude = -71.9675,
    String location = 'Cusco',
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl,
       _timeout = timeout,
       _latitude = latitude,
       _longitude = longitude,
       _location = location;

  final http.Client _client;
  final String _baseUrl;
  final Duration _timeout;
  final double _latitude;
  final double _longitude;
  final String _location;

  Uri get _uri => Uri.parse(_baseUrl).replace(
    path: '/v1/forecast',
    queryParameters: <String, String>{
      'latitude': _latitude.toString(),
      'longitude': _longitude.toString(),
      'current': 'temperature_2m,wind_speed_10m,weather_code',
      'timezone': 'America/Lima',
    },
  );

  /// Consulta la lectura actual y la traduce a [WeatherSnapshot].
  ///
  /// Errores: un código distinto de 200 lanza [WeatherHttpException]; un
  /// tiempo de espera agotado, [WeatherTimeoutException]; un fallo de red
  /// (`http.ClientException`, `SocketException`), [WeatherNetworkException];
  /// un JSON inválido o incompleto, [WeatherFormatException]; cualquier otro
  /// fallo, [WeatherUnknownException]. La interfaz muestra el mensaje de cada
  /// uno y ofrece reintentar.
  @override
  Future<WeatherSnapshot> fetchCurrent() async {
    try {
      final response = await _client.get(_uri).timeout(_timeout);
      if (response.statusCode != 200) {
        throw WeatherHttpException(response.statusCode);
      }

      final dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw const WeatherFormatException();
      }
      if (decoded is! Map<String, dynamic> ||
          decoded['current'] is! Map<String, dynamic>) {
        throw const WeatherFormatException();
      }

      try {
        return WeatherSnapshot.fromOpenMeteo(decoded, location: _location);
      } on WeatherException {
        rethrow;
      } catch (_) {
        throw const WeatherFormatException();
      }
    } on WeatherException {
      rethrow;
    } on TimeoutException {
      throw const WeatherTimeoutException();
    } on http.ClientException {
      throw const WeatherNetworkException();
    } on SocketException {
      throw const WeatherNetworkException();
    } catch (_) {
      throw const WeatherUnknownException();
    }
  }

  /// Cierra el cliente HTTP. Útil en pruebas y al liberar recursos.
  void close() => _client.close();
}
