import 'package:bloc_test/bloc_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/errors/wallet_error_mapper.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/errors/wallet_data_exception.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

import '../support/test_data.dart';

/// El bloc no debe mostrar el mensaje en inglés del SDK: cada código de
/// Firestore se traduce a un aviso claro y accionable.
void main() {
  const fallback = 'No se pudo registrar el movimiento.';

  FirebaseException firestoreError(String code) => FirebaseException(
    plugin: 'cloud_firestore',
    code: code,
    message: 'English SDK message',
  );

  group('WalletErrorMapper', () {
    test('sin permisos pide volver a iniciar sesión', () {
      expect(
        WalletErrorMapper.messageFor(
          firestoreError('permission-denied'),
          fallback: fallback,
        ),
        WalletErrorMessages.permission,
      );
      expect(
        WalletErrorMapper.messageFor(
          firestoreError('unauthenticated'),
          fallback: fallback,
        ),
        WalletErrorMessages.permission,
      );
    });

    test('sin conexión avisa de la red y no de un fallo genérico', () {
      for (final code in <String>[
        'unavailable',
        'deadline-exceeded',
        'network-request-failed',
      ]) {
        expect(
          WalletErrorMapper.messageFor(firestoreError(code), fallback: fallback),
          WalletErrorMessages.network,
        );
      }
    });

    test('un documento inexistente pide actualizar la lista', () {
      expect(
        WalletErrorMapper.messageFor(
          firestoreError('not-found'),
          fallback: fallback,
        ),
        WalletErrorMessages.notFound,
      );
    });

    test('un error desconocido conserva el mensaje de la operación', () {
      expect(
        WalletErrorMapper.messageFor(
          Exception('sin conexión'),
          fallback: fallback,
        ),
        fallback,
      );
      expect(
        WalletErrorMapper.messageFor(
          firestoreError('codigo-inexistente'),
          fallback: fallback,
        ),
        fallback,
      );
    });

    test('la falta de sesión usa su propio mensaje', () {
      expect(
        WalletErrorMapper.messageFor(
          const WalletSessionException(WalletErrorMessages.noSession),
          fallback: fallback,
        ),
        WalletErrorMessages.noSession,
      );
    });

    test('un error de validación no filtra detalles internos', () {
      expect(
        WalletErrorMapper.messageFor(
          const WalletDataException('detalle interno'),
          fallback: fallback,
        ),
        fallback,
      );
    });
  });

  group('MovementsBloc · errores de Firestore', () {
    blocTest<MovementsBloc, MovementsState>(
      'traduce permission-denied al registrar un movimiento',
      build: () => MovementsBloc(
        repository: _FailingRepository(firestoreError('permission-denied')),
      ),
      seed: () => MovementsReady(
        WalletSummary(movements: <Movement>[incomeNovember]),
      ),
      act: (bloc) => bloc.add(MovementAdded(foodNovember)),
      expect: () => [const MovementsFailure(WalletErrorMessages.permission)],
    );

    blocTest<MovementsBloc, MovementsState>(
      'traduce unavailable al escuchar los movimientos',
      build: () => MovementsBloc(
        repository: _FailingRepository(firestoreError('unavailable')),
      ),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(WalletErrorMessages.network),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'avisa que el movimiento ya no existe al actualizarlo',
      build: () => MovementsBloc(
        repository: _FailingRepository(firestoreError('not-found')),
      ),
      seed: () => MovementsReady(
        WalletSummary(movements: <Movement>[incomeNovember]),
      ),
      act: (bloc) => bloc.add(MovementUpdated(foodNovember)),
      expect: () => [const MovementsFailure(WalletErrorMessages.notFound)],
    );

    blocTest<MovementsBloc, MovementsState>(
      'pide iniciar sesión cuando la billetera no tiene uid',
      build: () => MovementsBloc(
        repository: FirestoreWalletRepository(
          firestore: FakeFirebaseFirestore(),
          uidProvider: () => '',
        ),
      ),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(WalletErrorMessages.noSession),
      ],
    );
  });

  group('FirestoreWalletRepository · sesión', () {
    test('lanza WalletSessionException si no hay uid', () async {
      final repository = FirestoreWalletRepository(
        firestore: FakeFirebaseFirestore(),
        uidProvider: () => '  ',
      );

      await expectLater(
        repository.addMovement(foodNovember),
        throwsA(isA<WalletSessionException>()),
      );
    });
  });
}

/// Repositorio que falla siempre con el error indicado.
class _FailingRepository implements WalletRepository {
  _FailingRepository(this.error);

  final Object error;

  @override
  Stream<WalletSummary> watchSummary() => Stream<WalletSummary>.error(error);

  @override
  Future<void> addMovement(Movement movement) async => throw error;

  @override
  Future<void> updateMovement(Movement movement) async => throw error;

  @override
  Future<void> removeMovement(String movementId) async => throw error;

  @override
  Future<void> clearMovements() async => throw error;
}
