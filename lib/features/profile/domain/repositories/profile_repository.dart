import 'dart:typed_data';

import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';

/// Contrato del perfil del usuario.
///
/// La presentación depende de esta interfaz, nunca de Firestore ni de Cloud
/// Storage. Hay dos implementaciones: [FirestoreProfileRepository]
/// (producción) e [InMemoryProfileRepository] (demostración y pruebas).
abstract interface class ProfileRepository {
  /// Emite el perfil vigente y cada cambio posterior.
  ///
  /// Emite `null` mientras el documento `users/{uid}` no exista.
  Stream<UserProfile?> watchProfile(String uid);

  /// Crea el documento del perfil si aún no existe.
  ///
  /// Se invoca al registrarse y al abrir el perfil. Solo crea el documento del
  /// usuario con su correo: nunca inventa movimientos ni saldos.
  Future<void> ensureProfile({required String uid, required String email});

  /// Guarda nombre y apellidos en el perfil.
  Future<void> updateProfile({
    required String uid,
    required String firstName,
    required String lastName,
  });

  /// Sube la foto a Cloud Storage, guarda su URL en el perfil y la devuelve.
  Future<String> uploadProfilePhoto({
    required String uid,
    required Uint8List bytes,
    required String extension,
  });
}
