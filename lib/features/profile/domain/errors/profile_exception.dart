/// Error de la capa de datos del perfil.
///
/// El bloc no conoce Firestore ni Cloud Storage: recibe esta excepción de
/// dominio y emite un estado con un mensaje estable para el usuario.
class ProfileException implements Exception {
  const ProfileException(this.message);

  final String message;

  @override
  String toString() => 'ProfileException: $message';
}
