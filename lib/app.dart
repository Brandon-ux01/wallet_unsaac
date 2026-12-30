import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet_unsaac/app_dependencies.dart';
import 'package:wallet_unsaac/core/router/app_router.dart';
import 'package:wallet_unsaac/core/router/go_router_refresh_stream.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';
import 'package:wallet_unsaac/features/profile/domain/repositories/profile_repository.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_event.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather_event.dart';

/// Raíz de Wallet UNSAAC.
///
/// Orden de proveedores:
/// 1. Repositorios (interfaces) para todas las capas.
/// 2. `AuthBloc` y `ThemeCubit`, que viven durante toda la sesión.
/// 3. `MovementsBloc`, `WeatherBloc` y `ProfileBloc`, que se recrean cuando
///    cambia el usuario autenticado. Así un cambio de cuenta no reutiliza el
///    stream del usuario anterior.
///
/// El `GoRouter` se crea una sola vez en `initState` y se conecta al stream de
/// `AuthBloc` mediante `GoRouterRefreshStream`.
class WalletApp extends StatefulWidget {
  const WalletApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<WalletApp> createState() => _WalletAppState();
}

class _WalletAppState extends State<WalletApp> {
  late final AuthBloc _authBloc;
  late final ThemeCubit _themeCubit;
  late final GoRouterRefreshStream _refreshStream;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _themeCubit = ThemeCubit();
    _authBloc = AuthBloc(repository: widget.dependencies.authRepository);
    _refreshStream = GoRouterRefreshStream(_authBloc.stream);
    _router = createAppRouter(
      authBloc: _authBloc,
      refreshListenable: _refreshStream,
    );
    _authBloc.add(const AuthStarted());
  }

  @override
  void dispose() {
    _router.dispose();
    _refreshStream.dispose();
    _authBloc.close();
    _themeCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(
          value: widget.dependencies.authRepository,
        ),
        RepositoryProvider<WalletRepository>.value(
          value: widget.dependencies.walletRepository,
        ),
        RepositoryProvider<WeatherRepository>.value(
          value: widget.dependencies.weatherRepository,
        ),
        RepositoryProvider<ProfileRepository>.value(
          value: widget.dependencies.profileRepository,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: _authBloc),
          BlocProvider<ThemeCubit>.value(value: _themeCubit),
        ],
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, authState) {
            final sessionKey = authState is AuthAuthenticated
                ? authState.user.uid
                : 'anon';
            final user = authState is AuthAuthenticated ? authState.user : null;
            return MultiBlocProvider(
              key: ValueKey<String>('session-$sessionKey'),
              providers: [
                BlocProvider<MovementsBloc>(
                  create: (context) => MovementsBloc(
                    repository: context.read<WalletRepository>(),
                  )..add(const MovementsStarted()),
                ),
                BlocProvider<WeatherBloc>(
                  create: (context) => WeatherBloc(
                    repository: context.read<WeatherRepository>(),
                  )..add(const WeatherLoadRequested()),
                ),
                BlocProvider<ProfileBloc>(
                  // El perfil pertenece a la sesión: al cambiar de cuenta se
                  // recrea el bloc con el uid nuevo.
                  create: (context) => ProfileBloc(
                    repository: context.read<ProfileRepository>(),
                    uid: user?.uid ?? '',
                    email: user?.email ?? '',
                  )..add(const ProfileStarted()),
                ),
              ],
              child: BlocBuilder<ThemeCubit, ThemeMode>(
                builder: (context, mode) {
                  return MaterialApp.router(
                    title: 'Wallet UNSAAC',
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.light(),
                    darkTheme: AppTheme.dark(),
                    themeMode: mode,
                    routerConfig: _router,
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
