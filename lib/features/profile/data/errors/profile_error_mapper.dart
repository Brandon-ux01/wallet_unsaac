import 'package:firebase_core/firebase_core.dart';
import 'package:wallet_unsaac/features/profile/domain/errors/profile_exception.dart';

/// Mensajes estables que la interfaz muestra al usuario.
///
/// Se centralizan para que las pruebas y la pantalla usen el mismo texto y
/// nunca se filtre el mensaje crudo del SDK (en inglés y con detalles
/// internos).
abstract final class ProfileErrorMessages {
  static const String load =
      'No se pudo cargar tu perfil. Revisa tu conexión e inténtalo de nuevo.';
  static const String save =
      'No se pudieron guardar los cambios. Inténtalo de nuevo.';
  static const String photo = 'No se pudo subir la foto de perfil.';
  static const String permission =
      'No tienes permiso para modificar este perfil.';
  static const String network =
      'Sin conexión. Revisa tu internet e inténtalo de nuevo.';
  static const String photoTooLarge =
      'La imagen es demasiado grande. Elige una menor a 5 MB.';
  static const String invalidName =
      'Ingresa tu nombre y tus apellidos (mínimo 2 letras cada uno).';
  static const String nameTooLong =
      'El nombre no puede superar los 60 caracteres.';
  static const String noSession =
      'No hay una sesión activa para leer el perfil.';
  static const String unknown =
      'No se pudo completar la operación con tu perfil. Inténtalo de nuevo.';
}

/// Traduce errores de Firestore, Cloud Storage y del repositorio en memoria a
/// mensajes accionables para el usuario.
abstract final class ProfileErrorMapper {
  static String messageFor(Object error) {
    if (error is ProfileException) return error.message;

    final String? code = switch (error) {
      FirebaseException(:final code) => code,
      _ => null,
    };

    if (code == null) return ProfileErrorMessages.unknown;

    return switch (code) {
      'permission-denied' ||
      'unauthenticated' ||
      'storage/unauthorized' ||
      'storage/unauthenticated' => ProfileErrorMessages.permission,
      'unavailable' ||
      'deadline-exceeded' ||
      'network-request-failed' => ProfileErrorMessages.network,
      'storage/retry-limit-exceeded' ||
      'storage/canceled' ||
      'storage/unknown' => ProfileErrorMessages.photo,
      _ => ProfileErrorMessages.unknown,
    };
  }
}
