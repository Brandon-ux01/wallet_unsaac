import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';

import '../support/fakes/fake_auth_repository.dart';

void main() {
  group('AuthBloc', () {
    late FakeAuthRepository repository;

    setUp(() {
      repository = FakeAuthRepository(latency: Duration.zero);
    });

    tearDown(() => repository.dispose());

    blocTest<AuthBloc, AuthState>(
      'emite carga y sesión autenticada al iniciar sesión',
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(
        const AuthSignInRequested(
          email: FakeAuthRepository.defaultEmail,
          password: FakeAuthRepository.defaultPassword,
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthAuthenticated>()],
    );

    blocTest<AuthBloc, AuthState>(
      'emite carga y fallo cuando las credenciales son inválidas',
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(
        const AuthSignInRequested(
          email: FakeAuthRepository.defaultEmail,
          password: 'incorrecta',
        ),
      ),
      expect: () => [const AuthLoading(), isA<AuthFailure>()],
    );

    blocTest<AuthBloc, AuthState>(
      'emite carga y sesión no autenticada al cerrar sesión',
      setUp: () async {
        await repository.signIn(
          email: FakeAuthRepository.defaultEmail,
          password: FakeAuthRepository.defaultPassword,
        );
      },
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(const AuthSignOutRequested()),
      expect: () => [const AuthLoading(), const AuthUnauthenticated()],
    );
  });
}
