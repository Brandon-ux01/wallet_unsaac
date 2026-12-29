# Wallet UNSAAC — Release Candidate 2.0.0+2

Aplicación Flutter de finanzas personales con arquitectura presentación → dominio ← datos, BLoC, GoRouter, repositorios demo/Firebase, Firestore, Open-Meteo y panel financiero.

## Requisitos
Flutter 3.44.9 / Dart 3.12.2 indicados en la guía; el proyecto requiere Dart `^3.12.0`.

## Ejecución demo
1. `flutter pub get`
2. Mantener `USE_FIREBASE=false` en configuración de ejecución.
3. `flutter run`

La demo no necesita credenciales Firebase. Para Firebase, configurar el proyecto propio y `firebase_options.dart` sin subir secretos.

## Verificación
Ejecutar `flutter analyze`, `flutter test`, `flutter test --coverage` y `./tool/verificar_entrega.sh --coverage` en un entorno con SDK Flutter compatible. No se reportan resultados de comandos no ejecutados.

## Release Android
Configurar `android/key.properties` a partir de `android/key.properties.example` y ejecutar `flutter build appbundle --release`. Si no hay archivo de firma, Gradle usa firma debug como respaldo; no distribuir ese artefacto.

## Funcionalidad
- BLoC de movimientos y actualización reactiva del resumen
- Restauración y control de sesión/rutas
- CRUD Firestore con reglas por UID
- Consulta de clima Open-Meteo con retry y errores diferenciados
- Panel con filtros, agregación de gastos y saldo mensual
- Guías de seguridad, rendimiento y checklist en `docs/`

## Limitaciones
Las pruebas y cobertura deben ejecutarse localmente. La integración Firebase requiere configuración del proyecto; el modo demo es el comportamiento inicial.
