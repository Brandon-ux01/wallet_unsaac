import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/profile/data/errors/profile_error_mapper.dart';
import 'package:wallet_unsaac/features/profile/domain/errors/profile_exception.dart';

/// Un fallo de permisos, de red o de Storage no debe llegar al usuario como el
/// mensaje en inglés del SDK.
void main() {
  FirebaseException error(String code) =>
      FirebaseException(plugin: 'cloud_firestore', code: code);

  test('un ProfileException conserva su mensaje listo para el usuario', () {
    expect(
      ProfileErrorMapper.messageFor(
        const ProfileException(ProfileErrorMessages.invalidName),
      ),
      ProfileErrorMessages.invalidName,
    );
  });

  test('sin permisos explica que el perfil es de otro usuario', () {
    for (final code in <String>[
      'permission-denied',
      'unauthenticated',
      'storage/unauthorized',
      'storage/unauthenticated',
    ]) {
      expect(
        ProfileErrorMapper.messageFor(error(code)),
        ProfileErrorMessages.permission,
      );
    }
  });

  test('sin conexión avisa de la red', () {
    for (final code in <String>[
      'unavailable',
      'deadline-exceeded',
      'network-request-failed',
    ]) {
      expect(
        ProfileErrorMapper.messageFor(error(code)),
        ProfileErrorMessages.network,
      );
    }
  });

  test('un fallo de Storage al subir la foto usa el mensaje de foto', () {
    for (final code in <String>[
      'storage/retry-limit-exceeded',
      'storage/canceled',
      'storage/unknown',
    ]) {
      expect(
        ProfileErrorMapper.messageFor(error(code)),
        ProfileErrorMessages.photo,
      );
    }
  });

  test('un error desconocido usa el mensaje genérico', () {
    expect(
      ProfileErrorMapper.messageFor(Exception('inesperado')),
      ProfileErrorMessages.unknown,
    );
  });
}
