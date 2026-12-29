import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/errors/wallet_data_exception.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_mapper.dart';

class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({required FirebaseFirestore firestore, required String Function() uidProvider})
      : _firestore = firestore, _uidProvider = uidProvider;
  final FirebaseFirestore _firestore;
  final String Function() _uidProvider;
  String get _uid {
    final uid = _uidProvider().trim();
    if (uid.isEmpty) throw const WalletDataException('No hay una sesión activa para leer la billetera.');
    return uid;
  }
  CollectionReference<Map<String,dynamic>> get _collection =>
      _firestore.collection('users').doc(_uid).collection('transactions');

  @override
  Stream<WalletSummary> watchSummary() => _collection.orderBy('date', descending: true).snapshots().map((snapshot) {
    final movements = snapshot.docs.map((doc) => MovementMapper.fromFirestore(doc.id, doc.data())).toList();
    return WalletSummary(movements: movements);
  });

  @override
  Future<void> addMovement(Movement movement) async {
    final collection = _collection;
    final ref = movement.id.trim().isEmpty ? collection.doc() : collection.doc(movement.id);
    await ref.set(MovementMapper.toFirestore(movement));
  }
  @override
  Future<void> updateMovement(Movement movement) async {
    if (movement.id.trim().isEmpty) throw const WalletDataException('El movimiento requiere un id para actualizarse.');
    await _collection.doc(movement.id).update(MovementMapper.toFirestore(movement));
  }
  @override
  Future<void> removeMovement(String movementId) async {
    if (movementId.trim().isEmpty) return;
    await _collection.doc(movementId).delete();
  }
  @override
  Future<void> clearMovements() async {
    final snapshot = await _collection.get();
    if (snapshot.docs.isEmpty) return;
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) { batch.delete(doc.reference); }
    await batch.commit();
  }
}
