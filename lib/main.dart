import 'package:flutter/material.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/app_dependencies.dart';
import 'package:wallet_unsaac/core/widgets/startup_error_app.dart';

/// Punto de entrada de Wallet UNSAAC.
///
/// Orden obligatorio:
/// 1. `WidgetsFlutterBinding.ensureInitialized()` habilita los canales de
///    plataforma antes de tocar servicios nativos.
/// 2. `AppDependencies.bootstrap()` inicializa Firebase (Authentication,
///    Cloud Firestore y Cloud Storage). No existe modo demo.
/// 3. `runApp` construye el árbol de widgets con las dependencias inyectadas.
///
/// Si Firebase no está configurado, `bootstrap` lanza [StateError] y se muestra
/// [StartupErrorApp] con el motivo, en lugar de arrancar con datos ficticios.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final dependencies = await AppDependencies.bootstrap();
    runApp(WalletApp(dependencies: dependencies));
  } on Object catch (error) {
    runApp(StartupErrorApp(message: _describeStartupError(error)));
  }
}

String _describeStartupError(Object error) {
  if (error is StateError) return error.message.toString();
  return 'No se pudo inicializar Firebase. Revisa tu conexión y la '
      'configuración del proyecto.\n\nDetalle: $error';
}
