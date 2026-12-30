import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/data/errors/wallet_error_mapper.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/errors/wallet_data_exception.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Movimientos del usuario en Cloud Firestore: `users/{uid}/transactions`.
///
/// El `uid` sale siempre de la sesión autenticada ([uidProvider]), nunca de la
/// interfaz: así un usuario no puede pedir los datos de otro. Las reglas de
/// `firestore.rules` aplican la misma condición del lado del servidor.
///
/// La lectura es un `snapshots()` ordenado por fecha descendente, de modo que
/// cualquier alta, edición o baja se refleja en la pantalla sin recargar. Las
/// escrituras no devuelven el resumen: el stream notifica el cambio.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    required FirebaseFirestore firestore,
    required String Function() uidProvider,
  }) : _firestore = firestore,
       _uidProvider = uidProvider;

  /// Límite de operaciones por batch de Firestore. El máximo del servidor es
  /// 500; se deja margen para no rozar el límite.
  static const int _batchLimit = 400;

  final FirebaseFirestore _firestore;
  final String Function() _uidProvider;

  /// `uid` de la sesión actual. Lanza [WalletSessionException] si no hay
  /// sesión: es preferible a consultar una ruta `users//transactions` inválida.
  String get _uid {
    final uid = _uidProvider().trim();
    if (uid.isEmpty) throw const WalletSessionException(WalletErrorMessages.noSession);
    return uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('users').doc(_uid).collection('transactions');

  @override
  Stream<WalletSummary> watchSummary() {
    return _collection.orderBy('date', descending: true).snapshots().map((
      snapshot,
    ) {
      final movements = snapshot.docs
          .map((doc) => MovementMapper.fromFirestore(doc.id, doc.data()))
          .toList(growable: false);
      return WalletSummary(movements: movements);
    });
  }

  @override
  Future<void> addMovement(Movement movement) async {
    final collection = _collection;
    // Sin id, Firestore genera uno estable y único.
    final reference = movement.id.trim().isEmpty
        ? collection.doc()
        : collection.doc(movement.id);
    await reference.set(MovementMapper.toFirestore(movement));
  }

  @override
  Future<void> updateMovement(Movement movement) async {
    final id = movement.id.trim();
    if (id.isEmpty) {
      throw const WalletDataException(
        'El movimiento requiere un id para actualizarse.',
      );
    }
    // `update` falla con `not-found` si el documento ya no existe; el mapper
    // de errores lo convierte en un aviso claro para el usuario.
    await _collection.doc(id).update(MovementMapper.toFirestore(movement));
  }

  @override
  Future<void> removeMovement(String movementId) async {
    final id = movementId.trim();
    if (id.isEmpty) return;
    // Borrar un documento inexistente no es un error: la operación es
    // idempotente.
    await _collection.doc(id).delete();
  }

  @override
  Future<void> clearMovements() async {
    final snapshot = await _collection.get();
    if (snapshot.docs.isEmpty) return;

    // Se borra en tandas: un usuario con más de 500 movimientos superaría el
    // máximo de operaciones de un batch de Firestore.
    for (var start = 0; start < snapshot.docs.length; start += _batchLimit) {
      final end = (start + _batchLimit) < snapshot.docs.length
          ? start + _batchLimit
          : snapshot.docs.length;
      final batch = _firestore.batch();
      for (final doc in snapshot.docs.sublist(start, end)) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
  }
}
