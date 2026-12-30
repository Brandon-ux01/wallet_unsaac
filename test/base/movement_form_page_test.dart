import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/movement_form_page.dart';

import '../support/fakes/in_memory_wallet_repository.dart';
import '../support/test_data.dart';

/// Formulario de alta y edición: validación, guardado y aviso de movimiento
/// inexistente. Usa el `MovementsBloc` real sobre el doble en memoria.
void main() {
  group('MovementFormPage', () {
    testWidgets('valida descripción y monto antes de guardar', (tester) async {
      final harness = await _pumpForm(tester);
      await _openNew(tester);

      await tester.tap(find.byKey(const ValueKey('movement-save')));
      await tester.pump();

      expect(
        find.text('Escribe una descripción de al menos 3 caracteres.'),
        findsOneWidget,
      );
      expect(find.text('Ingresa un monto mayor a cero.'), findsOneWidget);
      expect((harness.bloc.state as MovementsReady).summary.movements, isEmpty);
    });

    testWidgets('registra un egreso con descripción, monto y fecha', (
      tester,
    ) async {
      final harness = await _pumpForm(tester);
      await _openNew(tester);

      await tester.enterText(
        find.byKey(const ValueKey('movement-title')),
        'Almuerzo en el comedor',
      );
      await tester.enterText(
        find.byKey(const ValueKey('movement-amount')),
        '12.50',
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('movement-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final movements = (harness.bloc.state as MovementsReady)
          .summary
          .movements;
      expect(movements, hasLength(1));
      expect(movements.single.title, 'Almuerzo en el comedor');
      expect(movements.single.amount, 12.5);
      expect(movements.single.type, MovementType.expense);
      expect(find.text('Inicio'), findsOneWidget);
    });

    testWidgets('rechaza un monto cero', (tester) async {
      await _pumpForm(tester);
      await _openNew(tester);

      await tester.enterText(
        find.byKey(const ValueKey('movement-title')),
        'Propina',
      );
      await tester.enterText(
        find.byKey(const ValueKey('movement-amount')),
        '0',
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('movement-save')));
      await tester.pump();

      expect(find.text('Ingresa un monto mayor a cero.'), findsOneWidget);
    });

    testWidgets('edita un movimiento existente y guarda los cambios', (
      tester,
    ) async {
      final harness = await _pumpForm(
        tester,
        movements: <Movement>[foodNovember],
      );

      await tester.tap(find.byKey(const ValueKey('go-edit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Editar movimiento'), findsOneWidget);
      expect(find.text(foodNovember.title), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('movement-amount')),
        '75',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('movement-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final updated = (harness.bloc.state as MovementsReady)
          .summary
          .movements
          .firstWhere((movement) => movement.id == foodNovember.id);
      expect(updated.amount, 75);
      expect(updated.title, foodNovember.title);
    });

    testWidgets('avisa cuando el movimiento a editar ya no existe', (
      tester,
    ) async {
      await _pumpForm(tester);

      await tester.tap(find.byKey(const ValueKey('go-missing')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text(
          'El movimiento ya no existe. Puede haber sido eliminado.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Volver'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Inicio'), findsOneWidget);
    });
  });
}

/// Abre la pantalla de alta desde el inicio del enrutador de prueba.
Future<void> _openNew(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('go-new')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Monta el formulario con un enrutador mínimo: inicio, alta, edición y un id
/// inexistente. Devuelve el bloc para inspeccionar el resumen tras guardar.
Future<({MovementsBloc bloc})> _pumpForm(
  WidgetTester tester, {
  List<Movement> movements = const <Movement>[],
}) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final repository = InMemoryWalletRepository(
    latency: Duration.zero,
    movements: movements,
    seedSample: false,
  );
  final bloc = MovementsBloc(repository: repository)
    ..add(const MovementsStarted());
  // El bloc no se cierra en `tearDown`: `close()` espera a que termine el
  // `emit.forEach` que escucha un stream siempre vivo y dejaría la prueba
  // colgada.

  final router = GoRouter(
    initialLocation: '/wallet',
    routes: <RouteBase>[
      GoRoute(
        path: '/wallet',
        builder: (context, state) => Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Inicio'),
                TextButton(
                  key: const ValueKey('go-new'),
                  onPressed: () => context.push('/new'),
                  child: const Text('Nuevo'),
                ),
                TextButton(
                  key: const ValueKey('go-edit'),
                  onPressed: () => context.push('/movement/${foodNovember.id}'),
                  child: const Text('Editar'),
                ),
                TextButton(
                  key: const ValueKey('go-missing'),
                  onPressed: () => context.push('/movement/no-existe'),
                  child: const Text('Inexistente'),
                ),
              ],
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/new',
        builder: (context, state) => const MovementFormPage(),
      ),
      GoRoute(
        path: '/movement/:id',
        builder: (context, state) => MovementFormPage(
          movementId: state.pathParameters['id'],
        ),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    BlocProvider<MovementsBloc>.value(
      value: bloc,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  return (bloc: bloc);
}
