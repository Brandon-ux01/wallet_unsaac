import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';

/// Traduce entre la entidad [UserProfile] y el documento `users/{uid}`.
///
/// La entidad no importa Firebase: aquí solo se arman y leen mapas simples,
/// de modo que el mismo mapeo sirve para Firestore y para los dobles en
/// memoria de las pruebas.
abstract final class ProfileMapper {
  /// Documento inicial del perfil: solo el correo (de solo lectura).
  ///
  /// Los campos editables se omiten para que, si dos dispositivos crean el
  /// documento a la vez, ninguno sobrescriba un nombre o una foto ya guardados.
  static Map<String, Object?> createPayload({required String email}) {
    return <String, Object?>{'email': email.trim()};
  }

  static Map<String, Object?> namePayload({
    required String firstName,
    required String lastName,
  }) {
    return <String, Object?>{
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
    };
  }

  static Map<String, Object?> photoPayload(String photoUrl) {
    return <String, Object?>{'photoUrl': photoUrl.trim()};
  }

  /// Lee el documento tolerando campos ausentes o con tipos inesperados.
  static UserProfile fromFirestore(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      email: data['email']?.toString() ?? '',
      firstName: data['firstName']?.toString() ?? '',
      lastName: data['lastName']?.toString() ?? '',
      photoUrl: data['photoUrl']?.toString() ?? '',
    );
  }
}
