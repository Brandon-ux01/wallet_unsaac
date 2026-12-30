import 'package:firebase_core/firebase_core.dart';
import 'package:wallet_unsaac/features/wallet/domain/errors/wallet_data_exception.dart';

/// Mensajes estables que la interfaz muestra cuando Firestore falla.
///
/// Se centralizan para que las pruebas y las pantallas usen el mismo texto y
/// nunca se muestre el mensaje crudo del SDK (en inglés y con detalles
/// internos).
abstract final class WalletErrorMessages {
  static const String permission =
      'No tienes permiso para acceder a estos movimientos. '
      'Cierra sesión y vuelve a entrar con tu cuenta.';
  static const String network =
      'Sin conexión con el servidor. Revisa tu internet e inténtalo de nuevo.';
  static const String notFound =
      'El movimiento ya no existe. Actualiza la lista e inténtalo otra vez.';
  static const String unavailable =
      'El servicio no está disponible en este momento. Inténtalo más tarde.';
  static const String noSession =
      'No hay una sesión activa. Vuelve a iniciar sesión para ver tus '
      'movimientos.';
}

/// Traduce errores de Cloud Firestore (y de los dobles de prueba) a mensajes
/// accionables para el usuario.
///
/// Cualquier error no reconocido devuelve [fallback]: el mensaje propio de la
/// operación que falló (`MovementsBloc.addFailureMessage`, etc.).
abstract final class WalletErrorMapper {
  static String messageFor(Object error, {required String fallback}) {
    // Sin sesión: el mensaje explica que debe volver a iniciar sesión.
    if (error is WalletSessionException) return error.message;
    // Errores de validación del repositorio: el bloc muestra su mensaje
    // estable para no filtrar detalles internos.
    if (error is WalletDataException) return fallback;

    final String? code = switch (error) {
      FirebaseException(:final code) => code,
      _ => null,
    };
    if (code == null) return fallback;

    return switch (code) {
      'permission-denied' || 'unauthenticated' => WalletErrorMessages.permission,
      'unavailable' ||
      'deadline-exceeded' ||
      'network-request-failed' => WalletErrorMessages.network,
      'not-found' => WalletErrorMessages.notFound,
      'failed-precondition' ||
      'aborted' ||
      'resource-exhausted' ||
      'internal' => WalletErrorMessages.unavailable,
      _ => fallback,
    };
  }
}
