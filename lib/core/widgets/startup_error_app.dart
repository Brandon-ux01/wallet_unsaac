import 'package:flutter/material.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';

/// Pantalla mínima que se muestra cuando la aplicación no puede arrancar.
///
/// Sucede, por ejemplo, si `lib/firebase_options.dart` todavía contiene
/// marcadores `REEMPLAZAR_...`. Wallet UNSAAC no tiene modo demo: sin Firebase
/// no hay datos que mostrar, así que se informa del problema con instrucciones
/// en lugar de caerse o inventar información.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.message});

  /// Explicación del fallo, ya redactada en español.
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wallet UNSAAC',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Builder(
                builder: (context) {
                  final theme = Theme.of(context);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.settings_suggest_outlined,
                        size: 56,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No se pudo iniciar Wallet UNSAAC',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'La aplicación trabaja solo contra Firebase: no hay modo '
                        'demo ni usuarios ficticios. Configura el proyecto y '
                        'vuelve a abrirla.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
