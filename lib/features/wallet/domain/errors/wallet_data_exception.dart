/// Error de la capa de datos de la billetera.
///
/// El bloc no conoce detalles de Firestore: recibe una excepción y delega en
/// `WalletErrorMapper` la traducción a un mensaje estable para el usuario.
class WalletDataException implements Exception {
  const WalletDataException(this.message);

  final String message;

  @override
  String toString() => 'WalletDataException: $message';
}

/// No hay sesión activa: la operación no puede identificar al dueño de los
/// datos (`users/{uid}/transactions`).
///
/// Es un [WalletDataException] más específico para que la interfaz muestre
/// "vuelve a iniciar sesión" en lugar de un error genérico de red.
class WalletSessionException extends WalletDataException {
  const WalletSessionException(super.message);
}
