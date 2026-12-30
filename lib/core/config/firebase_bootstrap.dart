import 'package:firebase_core/firebase_core.dart';
import 'package:wallet_unsaac/firebase_options.dart';

/// Inicialización defensiva de Firebase.
///
/// La aplicación no arranca sin Firebase: si `firebase_options.dart` todavía
/// contiene los marcadores `REEMPLAZAR_...`, [initialize] lanza [StateError]
/// con instrucciones claras y `main` muestra una pantalla de error en lugar de
/// caerse. Así un clon sin configurar nunca finge funcionar con datos falsos.
abstract final class FirebaseBootstrap {
  /// `true` cuando `firebase_options.dart` fue generado por FlutterFire.
  static bool get isConfigured {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      return options.apiKey.isNotEmpty &&
          !options.apiKey.startsWith('REEMPLAZAR') &&
          options.projectId.isNotEmpty &&
          !options.projectId.startsWith('REEMPLAZAR');
    } catch (_) {
      return false;
    }
  }

  /// Inicializa Firebase. Lanza [StateError] si `firebase_options.dart` aún
  /// contiene marcadores de posición.
  static Future<void> initialize() async {
    if (!isConfigured) {
      throw StateError(
        'Firebase no está configurado: lib/firebase_options.dart aún contiene '
        'marcadores REEMPLAZAR_.... Ejecuta `flutterfire configure` para '
        'generar la configuración real del proyecto.',
      );
    }
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}
