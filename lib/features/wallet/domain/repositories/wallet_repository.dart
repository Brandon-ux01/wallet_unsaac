import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Contrato de la capa de datos de la billetera.
///
/// La presentación y el dominio dependen de esta abstracción, nunca de una
/// implementación concreta. La aplicación usa `FirestoreWalletRepository`,
/// que aísla los datos por `uid`; las pruebas inyectan su propio doble.
///
/// El contrato es reactivo: `watchSummary` emite el resumen actual y cada
/// cambio posterior. Las operaciones de escritura no devuelven el resumen; el
/// bloc escucha el stream y se actualiza solo. Esa decisión evita estados
/// duplicados y refleja el comportamiento de Firestore.
///
/// El repositorio concreto se construye para un usuario autenticado: la ruta
/// `users/{uid}/transactions` se deriva del usuario actual.
abstract interface class WalletRepository {
  /// Emite el resumen vigente y cada cambio. El primer evento debe llegar al
  /// suscribirse, aunque la colección esté vacía.
  Stream<WalletSummary> watchSummary();

  /// Registra un movimiento. Si `movement.id` está vacío, el repositorio
  /// genera un identificador estable (Firestore lo hace con `doc()`).
  Future<void> addMovement(Movement movement);

  /// Actualiza un movimiento existente. Falla si el identificador no existe.
  Future<void> updateMovement(Movement movement);

  /// Elimina un movimiento. Si el identificador no existe, la operación es
  /// idempotente.
  Future<void> removeMovement(String movementId);

  /// Vacía el historial del usuario autenticado.
  Future<void> clearMovements();
}
