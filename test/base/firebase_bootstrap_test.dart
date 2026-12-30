import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/firebase_bootstrap.dart';

void main() {
  test('detecta una configuración real de Firebase', () {
    expect(
      FirebaseBootstrap.isConfigured,
      isTrue,
      reason:
          'lib/firebase_options.dart debe tener la configuración real del '
          'proyecto (sin marcadores REEMPLAZAR_...).',
    );
  });
}
