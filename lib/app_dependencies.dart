import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/core/config/app_config.dart';
import 'package:wallet_unsaac/core/config/firebase_bootstrap.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/profile/data/repositories/firestore_profile_repository.dart';
import 'package:wallet_unsaac/features/profile/domain/repositories/profile_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/http_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Dependencias de la aplicación, inyectadas desde el punto de entrada.
///
/// Esta clase es el único lugar que decide qué adaptador concreto se usa:
/// siempre los reales de Firebase (Authentication + Cloud Firestore + Cloud
/// Storage). No existe modo demo ni usuarios ficticios: un fallo de
/// configuración se detiene en [FirebaseBootstrap] y nunca se sustituye por
/// datos en memoria.
///
/// Las pantallas y los blocs solo ven las interfaces de dominio, de modo que
/// las pruebas pueden inyectar dobles propios sin tocar producción.
class AppDependencies {
  const AppDependencies({
    required this.authRepository,
    required this.walletRepository,
    required this.profileRepository,
    required this.weatherRepository,
  });

  final AuthRepository authRepository;
  final WalletRepository walletRepository;
  final ProfileRepository profileRepository;
  final WeatherRepository weatherRepository;

  /// Inicializa Firebase y construye los adaptadores reales.
  ///
  /// [FirebaseAuthRepository] recibe el repositorio de perfil para crear
  /// `users/{uid}` al registrarse o al iniciar sesión. Es el único lugar donde
  /// se siembra el perfil: nunca se inventan movimientos.
  ///
  /// Lanza [StateError] si `firebase_options.dart` no está configurado; `main`
  /// lo captura y muestra una pantalla de error clara.
  static Future<AppDependencies> bootstrap() async {
    await FirebaseBootstrap.initialize();
    final firestore = FirebaseFirestore.instance;
    final profiles = FirestoreProfileRepository(firestore: firestore);
    final auth = FirebaseAuthRepository(profiles: profiles);
    final wallet = FirestoreWalletRepository(
      firestore: firestore,
      uidProvider: () => auth.currentUser?.uid ?? '',
    );
    return AppDependencies(
      authRepository: auth,
      walletRepository: wallet,
      profileRepository: profiles,
      weatherRepository: HttpWeatherRepository(
        baseUrl: AppConfig.openMeteoBaseUrl,
        timeout: AppConfig.weatherTimeout,
      ),
    );
  }
}
