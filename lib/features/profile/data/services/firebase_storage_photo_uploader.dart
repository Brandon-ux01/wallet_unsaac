import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:wallet_unsaac/features/profile/data/errors/profile_error_mapper.dart';
import 'package:wallet_unsaac/features/profile/domain/errors/profile_exception.dart';

/// Firma de la subida de una imagen: devuelve la URL de descarga.
typedef PhotoUploader = Future<String> Function({
  required String uid,
  required Uint8List bytes,
  required String extension,
});

/// Sube fotos de perfil a Firebase Storage.
///
/// La ruta es `users/{uid}/profile/avatar_<marca>.<ext>`. `storage.rules` solo
/// permite que el dueño de la sesión lea y escriba dentro de su carpeta, así
/// que la ruta debe empezar siempre por el uid autenticado. El nombre incluye
/// una marca de tiempo para que el navegador y la app no reutilicen una imagen
/// antigua en caché cuando el usuario cambia de foto.
class FirebaseStoragePhotoUploader {
  FirebaseStoragePhotoUploader({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  Future<String> upload({
    required String uid,
    required Uint8List bytes,
    required String extension,
  }) async {
    try {
      final ref = _storage
          .ref()
          .child(
            'users/$uid/profile/'
            'avatar_${DateTime.now().millisecondsSinceEpoch}.$extension',
          );
      final task = await ref.putData(
        bytes,
        SettableMetadata(contentType: contentTypeFor(extension)),
      );
      return await task.ref.getDownloadURL();
    } on FirebaseException catch (error) {
      throw ProfileException(ProfileErrorMapper.messageFor(error));
    } on Exception {
      throw const ProfileException(ProfileErrorMessages.photo);
    }
  }

  /// Tipo MIME que se guarda junto a la imagen.
  static String contentTypeFor(String extension) {
    return switch (extension.trim().toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      _ => 'image/jpeg',
    };
  }
}
