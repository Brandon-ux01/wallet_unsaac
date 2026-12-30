import 'package:equatable/equatable.dart';

/// Límites de validación del perfil.
///
/// Se declaran en el dominio para que la interfaz, el bloc y los repositorios
/// usen exactamente los mismos valores y las reglas de Firestore/Storage no se
/// queden cortas.
abstract final class ProfileLimits {
  /// Longitud máxima de cada campo de nombre.
  static const int maxNameLength = 60;

  /// Longitud mínima del nombre y de los apellidos.
  static const int minNameLength = 2;

  /// Tamaño máximo de la foto de perfil (5 MB), igual que `storage.rules`.
  static const int maxPhotoBytes = 5 * 1024 * 1024;
}

/// Perfil editable del usuario.
///
/// Es una entidad de dominio: no contiene tipos de Firebase. El correo es de
/// solo lectura (lo administra Authentication) y la foto se guarda como URL de
/// descarga de Firebase Storage.
class UserProfile extends Equatable {
  const UserProfile({
    required this.uid,
    required this.email,
    this.firstName = '',
    this.lastName = '',
    this.photoUrl = '',
  });

  final String uid;
  final String email;
  final String firstName;
  final String lastName;

  /// URL de descarga de la foto; cadena vacía cuando el usuario no tiene foto.
  final String photoUrl;

  /// Nombre completo listo para mostrar. Si aún no se registra, usa el correo.
  String get displayName {
    final full = '$firstName $lastName'.trim().replaceAll(RegExp(r'\s+'), ' ');
    return full.isEmpty ? email : full;
  }

  /// `true` cuando el usuario ya guardó nombre y apellidos.
  bool get hasName =>
      firstName.trim().isNotEmpty && lastName.trim().isNotEmpty;

  /// `true` cuando hay una foto almacenada en Storage.
  bool get hasPhoto => photoUrl.trim().isNotEmpty;

  /// Iniciales para el avatar cuando no hay foto: "Ana Torres" → "AT".
  String get initials {
    final first = _firstLetter(firstName);
    final last = _firstLetter(lastName);
    final combined = '$first$last';
    if (combined.isNotEmpty) return combined;
    final fromEmail = _firstLetter(email);
    return fromEmail.isEmpty ? '?' : fromEmail;
  }

  UserProfile copyWith({
    String? email,
    String? firstName,
    String? lastName,
    String? photoUrl,
  }) {
    return UserProfile(
      uid: uid,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }

  static String _firstLetter(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? '' : trimmed.substring(0, 1).toUpperCase();
  }

  @override
  List<Object?> get props => [uid, email, firstName, lastName, photoUrl];
}
