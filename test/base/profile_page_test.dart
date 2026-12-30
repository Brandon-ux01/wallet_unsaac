import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:wallet_unsaac/features/profile/data/repositories/in_memory_profile_repository.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_event.dart';
import 'package:wallet_unsaac/features/profile/presentation/pages/profile_page.dart';

const String profileUid = 'uid-ana';
const String profileEmail = 'ana@unsaac.edu.pe';
const UserProfile savedProfile = UserProfile(
  uid: profileUid,
  email: profileEmail,
  firstName: 'Ana',
  lastName: 'Torres',
);

void main() {
  group('ProfilePage', () {
    late InMemoryProfileRepository repository;
    late DemoAuthRepository authRepository;

    setUp(() {
      repository = InMemoryProfileRepository(
        latency: Duration.zero,
        profiles: const <UserProfile>[savedProfile],
      );
      authRepository = DemoAuthRepository(latency: Duration.zero);
      addTearDown(repository.dispose);
      addTearDown(authRepository.dispose);
    });

    testWidgets('muestra el perfil y guarda nombre y apellidos', (
      tester,
    ) async {
      await _pumpProfilePage(tester, repository, authRepository);

      expect(find.text('Ana Torres'), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Torres'), findsOneWidget);
      // El correo aparece en el encabezado y en el campo de solo lectura.
      expect(find.text(profileEmail), findsWidgets);

      await tester.enterText(
        find.byKey(const ValueKey('profile-first-name')),
        'Rosa',
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile-last-name')),
        'Quispe',
      );
      await tester.pump();

      await tester.ensureVisible(find.byKey(const ValueKey('profile-save')));
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(repository.profileOf(profileUid)?.displayName, 'Rosa Quispe');
      expect(find.text(ProfileBloc.savedMessage), findsOneWidget);
      expect(find.text('Rosa Quispe'), findsOneWidget);
    });

    testWidgets('valida nombres demasiado cortos antes de guardar', (
      tester,
    ) async {
      await _pumpProfilePage(tester, repository, authRepository);

      await tester.enterText(
        find.byKey(const ValueKey('profile-first-name')),
        'A',
      );
      await tester.pump();

      await tester.ensureVisible(find.byKey(const ValueKey('profile-save')));
      await tester.tap(find.byKey(const ValueKey('profile-save')));
      await tester.pump();

      expect(
        find.text('Ingresa tus nombres (mínimo 2 letras).'),
        findsOneWidget,
      );
      expect(repository.profileOf(profileUid)?.displayName, 'Ana Torres');
    });

    testWidgets('avisa cuando la galería no está disponible', (tester) async {
      // En las pruebas no hay plugin nativo de galería: se simula el fallo del
      // canal para comprobar que la pantalla muestra el aviso.
      const galleryChannel = MethodChannel('plugins.flutter.io/image_picker');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(galleryChannel, (call) async {
        throw PlatformException(code: 'photo_access_denied');
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(galleryChannel, null),
      );

      await _pumpProfilePage(tester, repository, authRepository);

      await tester.tap(find.byKey(const ValueKey('profile-change-photo')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('No se pudo abrir la galería. Inténtalo de nuevo.'),
        findsOneWidget,
      );
      expect(repository.profileOf(profileUid)?.hasPhoto, isFalse);
    });

    testWidgets('cambia el tema y cierra sesión', (tester) async {
      final blocs = await _pumpProfilePage(tester, repository, authRepository);

      await tester.tap(find.text('Tema oscuro'));
      await tester.pumpAndSettle();
      expect(blocs.theme.state, ThemeMode.dark);

      await tester.ensureVisible(find.byKey(const ValueKey('sign-out')));
      await tester.tap(find.byKey(const ValueKey('sign-out')));
      await tester.pumpAndSettle();

      expect(authRepository.currentUser, isNull);
      expect(find.text('Pantalla de acceso'), findsOneWidget);
    });
  });
}

/// Monta la pantalla de perfil con sus blocs reales y un enrutador mínimo.
Future<({AuthBloc auth, ProfileBloc profile, ThemeCubit theme})>
_pumpProfilePage(
  WidgetTester tester,
  InMemoryProfileRepository repository,
  DemoAuthRepository authRepository,
) async {
  tester.view.physicalSize = const Size(1080, 1920);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final auth = AuthBloc(repository: authRepository);
  final profile = ProfileBloc(
    repository: repository,
    uid: profileUid,
    email: profileEmail,
  )..add(const ProfileStarted());
  final theme = ThemeCubit();
  addTearDown(theme.close);
  addTearDown(auth.close);
  // `ProfileBloc` no se cierra aquí a propósito: mantiene un `emit.forEach`
  // sobre el repositorio y cerrarlo desde el `tearDown` (fuera de la zona de
  // tiempo simulado de `testWidgets`) deja el futuro pendiente para siempre.
  // El bloc queda sin listeners al terminar la prueba, así que no hay fugas de
  // temporizadores.

  final router = GoRouter(
    initialLocation: AppRoutes.profile,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Pantalla de acceso'))),
      ),
    ],
  );

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: auth),
        BlocProvider<ProfileBloc>.value(value: profile),
        BlocProvider<ThemeCubit>.value(value: theme),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  // Al cargar, la pantalla muestra un `CircularProgressIndicator`, así que
  // `pumpAndSettle` nunca terminaría: se avanza el reloj con pumps acotados.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 200));

  return (auth: auth, profile: profile, theme: theme);
}
