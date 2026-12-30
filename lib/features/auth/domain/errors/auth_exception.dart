/// Error de autenticación independiente del proveedor.
///
/// [code] replica los códigos de Firebase Auth (`user-not-found`,
/// `wrong-password`, `email-already-in-use`, etc.) para que el mapeo de
/// mensajes de `AuthErrorMapper` sea idéntico con el SDK real y con los dobles
/// de prueba.
class AuthException implements Exception {
  const AuthException(this.code, [String? message]) : message = message ?? code;

  final String code;
  final String message;

  @override
  String toString() => 'AuthException($code): $message';
}
