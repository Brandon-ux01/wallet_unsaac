import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/demo_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';

/// Restablecimiento de contraseña: el mensaje es el mismo exista o no la
/// cuenta, para no revelar qué correos están registrados.
void main() {
  group('AuthBloc · restablecer contraseña', () {
    late DemoAuthRepository repository;

    setUp(() {
      repository = DemoAuthRepository(latency: Duration.zero);
    });

    tearDown(() => repository.dispose());

    blocTest<AuthBloc, AuthState>(
      'emite AuthPasswordResetSent con el correo normalizado',
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(
        const AuthPasswordResetRequested(
          email: '  ${DemoAuthRepository.demoEmail} ',
        ),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthPasswordResetSent(DemoAuthRepository.demoEmail),
      ],
      verify: (_) => expect(
        repository.requestedPasswordResets,
        contains(DemoAuthRepository.demoEmail),
      ),
    );

    blocTest<AuthBloc, AuthState>(
      'responde igual cuando la cuenta no existe',
      build: () => AuthBloc(repository: repository),
      act: (bloc) => bloc.add(
        const AuthPasswordResetRequested(email: 'nadie@unsaac.edu.pe'),
      ),
      expect: () => [
        const AuthLoading(),
        const AuthPasswordResetSent('nadie@unsaac.edu.pe'),
      ],
      verify: (_) => expect(repository.requestedPasswordResets, isEmpty),
    );

    blocTest<AuthBloc, AuthState>(
      'rechaza un correo inválido con un fallo legible',
      build: () => AuthBloc(repository: repository),
      act: (bloc) =>
          bloc.add(const AuthPasswordResetRequested(email: 'sin-arroba')),
      expect: () => [const AuthLoading(), isA<AuthFailure>()],
    );
  });

  group('DemoAuthRepository · restablecer contraseña', () {
    late DemoAuthRepository repository;

    setUp(() {
      repository = DemoAuthRepository(latency: Duration.zero);
    });

    tearDown(() => repository.dispose());

    test('registra el restablecimiento solo de cuentas registradas', () async {
      await repository.sendPasswordResetEmail(DemoAuthRepository.demoEmail);
      await repository.sendPasswordResetEmail('nadie@unsaac.edu.pe');

      expect(repository.requestedPasswordResets, <String>{
        DemoAuthRepository.demoEmail,
      });
    });

    test('rechaza un correo con formato inválido', () async {
      await expectLater(
        repository.sendPasswordResetEmail('sin-arroba'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
