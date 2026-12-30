import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/data/errors/wallet_error_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Bloc que gobierna el resumen de movimientos de Wallet UNSAAC.
///
/// Recibe intenciones ([MovementsEvent]), consulta el repositorio y emite
/// estados ([MovementsState]). No conoce widgets, `BuildContext` ni Firebase:
/// esa separación permite probarlo con `blocTest` en milisegundos.
///
/// El flujo es reactivo: `MovementsStarted` se suscribe a
/// `repository.watchSummary()`; las escrituras (`MovementAdded`,
/// `MovementUpdated`, `MovementRemoved`, `MovementsCleared`) llaman al
/// repositorio y el stream emite el nuevo resumen. El bloc no vuelve a emitir
/// `MovementsReady` por su cuenta después de una escritura.
///
/// Los errores se traducen con [WalletErrorMapper]: un `permission-denied`, un
/// `unavailable` o un `not-found` de Firestore llegan al usuario como un
/// mensaje claro en lugar del texto en inglés del SDK.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required WalletRepository repository})
    : _repository = repository,
      super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementsCleared>(_onCleared);
  }

  final WalletRepository _repository;

  /// Mensajes estables que la interfaz puede mostrar tal cual. Al vivir en el
  /// bloc, las pruebas verifican el texto sin duplicarlo.
  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';
  static const String addFailureMessage = 'No se pudo registrar el movimiento.';
  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';
  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';
  static const String clearFailureMessage = 'No se pudo vaciar el historial.';

  /// Inicia la escucha del resumen con `emit.forEach`.
  ///
  /// El handler permanece activo mientras el stream esté vivo, por lo que
  /// emite [MovementsReady] en cada cambio. Los demás eventos se procesan de
  /// forma concurrente (comportamiento por defecto de `Bloc`), de modo que un
  /// alta o una baja no quedan bloqueadas por la escucha.
  ///
  /// Si la lectura falla (por ejemplo, sin conexión o sin permisos), se emite
  /// [MovementsFailure] con el mensaje traducido. Al fallar, `emit.forEach`
  /// cancela la suscripción; un nuevo `MovementsStarted` reintenta la carga.
  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    emit(const MovementsLoading());
    try {
      await emit.forEach<WalletSummary>(
        _repository.watchSummary(),
        onData: MovementsReady.new,
        onError: (error, stackTrace) => MovementsFailure(
          WalletErrorMapper.messageFor(error, fallback: loadFailureMessage),
        ),
      );
    } catch (error) {
      if (!emit.isDone) {
        emit(
          MovementsFailure(
            WalletErrorMapper.messageFor(error, fallback: loadFailureMessage),
          ),
        );
      }
    }
  }

  /// Registra un movimiento. En éxito no se emite estado: el stream notifica
  /// el nuevo resumen.
  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    try {
      await _repository.addMovement(event.movement);
    } catch (error) {
      _emitWriteFailure(emit, error, addFailureMessage);
    }
  }

  /// Actualiza un movimiento existente. En éxito, el stream emite el resumen
  /// actualizado.
  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) async {
    try {
      await _repository.updateMovement(event.movement);
    } catch (error) {
      _emitWriteFailure(emit, error, updateFailureMessage);
    }
  }

  /// Elimina un movimiento por su identificador.
  Future<void> _onRemoved(
    MovementRemoved event,
    Emitter<MovementsState> emit,
  ) async {
    try {
      await _repository.removeMovement(event.movementId);
    } catch (error) {
      _emitWriteFailure(emit, error, removeFailureMessage);
    }
  }

  /// Vacía el historial del usuario autenticado.
  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) async {
    try {
      await _repository.clearMovements();
    } catch (error) {
      _emitWriteFailure(emit, error, clearFailureMessage);
    }
  }

  /// Emite [MovementsFailure] con el mensaje del mapper solo si el bloc sigue
  /// abierto.
  void _emitWriteFailure(
    Emitter<MovementsState> emit,
    Object error,
    String fallback,
  ) {
    if (emit.isDone) return;
    emit(
      MovementsFailure(WalletErrorMapper.messageFor(error, fallback: fallback)),
    );
  }
}
