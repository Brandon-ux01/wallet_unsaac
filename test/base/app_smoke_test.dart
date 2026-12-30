import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/app_dependencies.dart';

import '../support/fakes/fake_auth_repository.dart';
import '../support/fakes/fake_weather_repository.dart';
import '../support/fakes/in_memory_profile_repository.dart';
import '../support/fakes/in_memory_wallet_repository.dart';

void main() {
  testWidgets('permite iniciar sesión y ver la billetera', (tester) async {
    final dependencies = AppDependencies(
      authRepository: FakeAuthRepository(latency: Duration.zero),
      walletRepository: InMemoryWalletRepository(latency: Duration.zero),
      profileRepository: InMemoryProfileRepository(latency: Duration.zero),
      weatherRepository: const FakeWeatherRepository(latency: Duration.zero),
    );

    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(WalletApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    expect(find.text('Wallet UNSAAC'), findsWidgets);
    expect(find.text('Inicia sesión'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('auth-email')),
      FakeAuthRepository.defaultEmail,
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      FakeAuthRepository.defaultPassword,
    );
    await tester.pump();

    await tester.ensureVisible(find.byKey(const ValueKey('auth-submit')));
    await tester.tap(find.byKey(const ValueKey('auth-submit')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Saldo disponible'), findsOneWidget);
    expect(find.text('Movimientos recientes'), findsOneWidget);
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });
}
