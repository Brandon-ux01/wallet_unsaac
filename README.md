# Wallet UNSAAC — Release Candidate 2.0.0+2

Aplicación Flutter de finanzas personales: registro e inicio de sesión con
Firebase Authentication, perfil editable con foto en Cloud Storage, movimientos
en Cloud Firestore aislados por UID y panel financiero con filtros y gráficas.
Arquitectura presentación → dominio ← datos, BLoC (`flutter_bloc`), navegación
con GoRouter y temas claro/oscuro con la identidad cian y negro.

**No existe modo demo ni usuarios ficticios.** La aplicación solo funciona
contra un proyecto de Firebase real: si la configuración falta, muestra una
pantalla de error con instrucciones en lugar de arrancar con datos falsos.

## Requisitos

- Flutter 3.44.9 / Dart 3.12.2 (el proyecto exige Dart `^3.12.0`).
- Proyecto de Firebase con **Authentication (Email/Password)**, **Cloud
  Firestore** y **Cloud Storage** habilitados.
- Android SDK, con emulador o dispositivo.

## Configuración de Firebase

| Elemento | Valor en este repositorio |
|---|---|
| Proyecto | `wallet-unsaac-588ff` |
| App Android | `pe.edu.unsaac.wallet_unsaac` · `1:693128117503:android:16514a48ff0889b8c2a0ca` |
| Opciones Dart | `lib/firebase_options.dart` (se regenera con `flutterfire configure`) |
| Opciones Android | `android/app/google-services.json` |
| Reglas | `firestore.rules`, `storage.rules`, declaradas en `firebase.json` |

`lib/firebase_options.dart` y `android/app/google-services.json` se versionan a
propósito: solo contienen identificadores públicos del cliente (apiKey de
Android, appId, projectId). Los secretos reales (`key.properties`, `*.jks`,
`*.keystore`, `.env`) están en `.gitignore`. La seguridad efectiva la aplican
las reglas de Firestore y Storage.

Pasos que no se pueden hacer desde el repositorio:

1. **Authentication → Sign-in method → Email/Password: habilitar.**
2. **Storage → Comenzar** para crear el bucket del proyecto.
3. Desplegar reglas: `firebase deploy --only firestore:rules,storage:rules`.

Si `lib/firebase_options.dart` vuelve a contener marcadores `REEMPLAZAR_...`,
`FirebaseBootstrap.initialize()` lanza un `StateError` y `main()` muestra
`StartupErrorApp` con el motivo.

## Ejecución

```bash
flutter pub get
flutter run                    # emulador o dispositivo Android
flutter build apk --debug      # APK de depuración
```

Variables opcionales con `--dart-define`: `OPEN_METEO_BASE_URL` y
`WEATHER_TIMEOUT_SECONDS` para el clima. `USE_FIREBASE` ya no existe: Firebase
es el único modo de ejecución.

## Verificación

```bash
flutter analyze        # 0 errores y 0 advertencias (21 avisos info del SDK)
flutter test           # 141 pruebas
flutter test --coverage   # cobertura 76,9 % (LH 1375 / LF 1788)
```

En Windows se incluyen `run_tests.ps1`, `run_checks.ps1` y `run_analyze.ps1`
como atajos locales que escriben el resultado en `.txt` temporales; no forman
parte de la aplicación y pueden borrarse antes de empaquetar.

## Release Android

Configurar `android/key.properties` a partir de `android/key.properties.example`
y ejecutar `flutter build appbundle --release`. Sin archivo de firma, Gradle usa
la firma debug como respaldo: no distribuir ese artefacto.

## Funcionalidad

- Registro, inicio de sesión y **restablecimiento de contraseña** por correo con
  Firebase Authentication (sin credenciales de invitado).
- Perfil editable: nombre y apellidos, correo sincronizado desde Authentication,
  foto en Cloud Storage y avatar con iniciales como respaldo.
- CRUD completo de movimientos (descripción, monto, categoría, fecha y tipo) en
  `users/{uid}/transactions`, con lectura reactiva por `snapshots()`.
- Panel financiero conectado a los datos reales: ingresos, egresos, balance,
  gastos por categoría, saldo mensual y filtros por tipo y periodo.
- Errores de Firestore traducidos a mensajes claros (`permission-denied`,
  `unavailable`, `not-found`, falta de sesión) en lugar del texto del SDK.
- Clima de Open-Meteo con reintento y errores diferenciados.
- Tema claro/oscuro persistido en la sesión y cierre de sesión desde el perfil.
- Documentación de arquitectura, seguridad, rendimiento y publicación en `docs/`.

## Limitaciones

- La integración Firebase depende de la consola: proveedor Email/Password,
  bucket de Storage y reglas desplegadas. Sin eso, las operaciones devuelven un
  error legible, no datos simulados.
- El correo es de solo lectura en el perfil porque lo administra Authentication;
  cambiarlo requiere un flujo de verificación y reautenticación que no forma
  parte de este release.
- Las pruebas usan dobles en memoria (`test/support/fakes/`) y
  `fake_cloud_firestore`; no tocan ningún proyecto real.

---

# Informe de cambios — Hito 6: cierre total de Firebase (sin modo demo)

## 1. Resumen

Hasta el Hito 5 la app arrancaba en **modo demo** (`USE_FIREBASE=false`) con
`DemoAuthRepository` y `InMemoryWalletRepository` sembrado con 10 movimientos
ficticios. En este hito el modo demo **se elimina por completo**: los
repositorios en memoria salen de `lib/` y solo existen como dobles de prueba.

| Área | Antes | Ahora |
|---|---|---|
| Arranque | `USE_FIREBASE=false` por defecto → datos en memoria | Siempre Firebase; si falta configuración se muestra `StartupErrorApp` con el motivo |
| Autenticación | `DemoAuthRepository` accesible desde la app | Solo `FirebaseAuthRepository` (`lib/` sin usuarios ficticios) |
| Movimientos | `InMemoryWalletRepository` con 10 movimientos inventados | `FirestoreWalletRepository` en `users/{uid}/transactions` (CRUD + `snapshots()`) |
| Errores de Firestore | Mensaje genérico en inglés descartado | `WalletErrorMapper`: `permission-denied`, `unavailable`, `not-found`, sin sesión |
| Clima | `DemoWeatherRepository` si `USE_LIVE_WEATHER=false` | Solo Open-Meteo; el doble vive en `test/` |
| Código | 8 `TODO(hitoN)` obsoletos y 2 archivos en una sola línea | Sin `TODO`; `DashboardCalculator` y `MonthlyChart` reescritos legibles |
| Build | `AndroidManifest.xml` con un `\n` literal en el XML | XML corregido, `android:label="Wallet UNSAAC"` |

## 2. Eliminación del modo demo

- **`lib/app_dependencies.dart`**: `bootstrap()` ya no ramifica; inicializa
  `FirebaseBootstrap.initialize()`, crea `FirestoreProfileRepository`,
  `FirebaseAuthRepository(profiles: ...)` y `FirestoreWalletRepository` con
  `uidProvider: () => auth.currentUser?.uid ?? ''`, más `HttpWeatherRepository`.
  Se eliminaron `AppDependencies.demo()` y el campo `modeLabel` (no lo usaba
  ninguna pantalla).
- **`lib/core/config/app_config.dart`**: fuera `useFirebase` y `useLiveWeather`.
  Quedan solo `openMeteoBaseUrl`, `weatherTimeoutSeconds` y derivados.
- **`lib/main.dart`**: `try/catch` sobre `bootstrap()`; si falla muestra
  `StartupErrorApp` (`lib/core/widgets/startup_error_app.dart`) con el mensaje
  del `StateError`, en lugar de caerse o fingir datos.
- **`lib/core/config/firebase_bootstrap.dart`** y **`lib/firebase_options.dart`**:
  mensajes y comentarios actualizados (proyecto `wallet-unsaac-588ff` real, sin
  referencias a «modo demo»).
- **`lib/features/profile/presentation/pages/profile_page.dart`**: la tarjeta de
  información muestra siempre «Firebase Auth + Cloud Firestore + Storage» y
  «Open-Meteo en vivo»; se quitó el import de `AppConfig`.
- **Repositorios retirados de `lib/`** (movidos a `test/support/fakes/`):
  `in_memory_wallet_repository.dart`, `in_memory_profile_repository.dart`,
  `demo_weather_repository.dart` y `demo_auth_repository.dart`. Este último se
  renombró a `FakeAuthRepository` (`fake_auth_repository.dart`) con la cuenta de
  prueba `estudiante@unsaac.edu.pe` / `clave1234` en vez de
  `demo@unsaac.edu.pe`; la meteorológica es `FakeWeatherRepository`.
- **Documentación de dominio** (`auth_repository.dart`, `wallet_repository.dart`,
  `profile_repository.dart`, `weather_repository.dart`, `auth_error_mapper.dart`,
  `profile_error_mapper.dart`, `auth_exception.dart`, `auth_page.dart`): ya no
  citan implementaciones inexistentes.

## 3. Movimientos: CRUD real y errores claros

`lib/features/wallet/data/repositories/firestore_wallet_repository.dart`:

- Alta: `collection.doc()` deja que Firestore genere el id si `movement.id` está
  vacío; si viene con id, se respeta.
- Edición: `update()` (falla con `not-found` si el documento ya no existe; el
  mapper lo convierte en «El movimiento ya no existe…»).
- Baja: idempotente.
- `clearMovements()`: borra en **tandas de 400** para no superar el máximo de
  500 operaciones por batch cuando el usuario tiene muchos movimientos.
- Sin sesión: lanza `WalletSessionException` (subclase de `WalletDataException`,
  así las pruebas existentes siguen siendo válidas) en lugar de consultar
  `users//transactions`.

**Nuevo** `lib/features/wallet/data/errors/wallet_error_mapper.dart`
(`WalletErrorMessages` + `WalletErrorMapper`): traduce
`permission-denied`/`unauthenticated`, `unavailable`/`deadline-exceeded`/
`network-request-failed`, `not-found`, `failed-precondition`/`aborted`/
`resource-exhausted`/`internal` y la falta de sesión; cualquier otro error
conserva el mensaje de la operación que falló.

`MovementsBloc` ahora:

- pasa `onError` a `emit.forEach`, de modo que un fallo de lectura emite
  `MovementsFailure` traducido y un nuevo `MovementsStarted` reintenta;
- usa el mapper en alta, edición, baja y vaciado mediante `_emitWriteFailure`;
- expandió las implementaciones de una línea en métodos legibles con su
  documentación (comportamiento idéntico: los 6 casos del Hito 1 siguen verdes).

## 4. Panel financiero conectado a los datos reales

El panel ya leía del `MovementsBloc` (por tanto, de Firestore) y delegaba el
cálculo en `DashboardCalculator`. En este hito:

- `lib/features/dashboard/domain/services/dashboard_calculator.dart` se reescribió
  de una sola línea a métodos documentados (`_matchesFilter`, `_expensesByCategory`,
  `_monthlyBalance`), **sin cambiar la semántica**: rango inclusivo por día,
  rango invertido vacío, categorías por monto descendente y empate alfabético,
  serie mensual cronológica.
- `lib/features/dashboard/presentation/widgets/monthly_chart.dart` se reescribió
  legible y ganó ejes: títulos de valores, etiquetas de mes, cuadrícula, bordes
  redondeados y *tooltip* con el saldo exacto. Las barras siguen siendo teal
  (superávit) y rojas (déficit), y la clave `Key('monthly-chart')` y el texto
  vacío se conservan para las pruebas.

## 5. Correcciones técnicas

1. **`AndroidManifest.xml` inválido**: la primera línea contenía los caracteres
   literales `\n` (bytes 92 y 110) en lugar de un salto de línea real, un residuo
   de una edición anterior. Se corrigió el XML, se añadió un comentario sobre los
   permisos y el nombre visible pasó de `wallet_unsaac` a `Wallet UNSAAC`
   (`INTERNET` ya estaba declarado y es el único permiso necesario).
2. **`.gitignore` vs. `google-services.json`**: se ignoraba
   `android/app/google-services.json` mientras `lib/firebase_options.dart` (con
   las mismas claves públicas) sí se versionaba, así que un clon no podía
   compilar. Se quitó esa regla y se documentó por qué: son identificadores
   públicos del cliente, no secretos.
3. **8 `TODO(hitoN)` obsoletos** en `auth_bloc.dart`, `movements_bloc.dart` (×4),
   `http_weather_repository.dart` y `weather_bloc.dart`: el código debajo ya
   estaba implementado, así que los comentarios se sustituyeron por su
   explicación real.
4. **Refactor de legibilidad**: `DashboardCalculator`, `MonthlyChart` y
   `MovementsBloc` dejan de estar comprimidos en una línea; el comportamiento no
   cambió (las 6 pruebas del Hito 1 y las 8 del calculador RC2 siguen verdes).
5. **`FirestoreWalletRepository.clearMovements`** troceado en tandas de 400.

## 6. Reglas de seguridad

No hicieron falta cambios: `firestore.rules` restringe `users/{uid}` a su dueño
y campos conocidos, y `users/{uid}/transactions/{txId}` a `request.auth.uid == uid`;
`storage.rules` limita `users/{uid}/profile/{file}` al dueño, solo `image/*` y
menos de 5 MB. `test/acceptance/hito3_rules_test.dart` y
`test/acceptance/hito5_profile_rules_test.dart` vigilan que no aparezca ninguna
regla abierta (`allow read, write: if true`).

## 7. Pruebas

Se actualizaron 10 archivos de prueba para apuntar a los dobles de
`test/support/fakes/` y se añadieron cinco nuevos:

| Archivo | Qué cubre |
|---|---|
| `test/base/wallet_error_handling_test.dart` (nuevo, 11 casos) | `WalletErrorMapper` con `permission-denied`, `unauthenticated`, `unavailable`, `deadline-exceeded`, `network-request-failed`, `not-found`, código desconocido, `WalletDataException` y `WalletSessionException`; `MovementsBloc` traduciendo errores al registrar, al escuchar y al actualizar; `FirestoreWalletRepository` lanzando `WalletSessionException` sin uid |
| `test/base/firestore_profile_repository_test.dart` (nuevo, 12 casos) | `FirestoreProfileRepository` sobre `FakeFirebaseFirestore`: lectura del perfil, valor por defecto sin documento, guardado, creación del documento, `ProfileException` cuando falta sesión, extensión de la foto saneada (`png/webp/gif/jpg` y desconocida → `jpg`), ruta `users/{uid}/profile/…` y errores `permission-denied`/`unavailable` traducidos |
| `test/base/movement_form_page_test.dart` (nuevo, 5 casos) | `MovementFormPage`: validación de descripción y monto, monto cero rechazado, registro de un egreso que llega al repositorio, edición de un movimiento existente y mensaje cuando el movimiento ya no existe |
| `test/base/profile_error_mapper_test.dart` (nuevo, 5 casos) | `ProfileErrorMapper`/`ProfileException`: conserva el mensaje listo para el usuario y traduce códigos de Firestore/Storage sin filtrar texto del SDK |
| `test/base/firebase_bootstrap_test.dart` (nuevo, 1 caso) | `FirebaseBootstrap` falla con `StateError` cuando la configuración conserva los marcadores `REEMPLAZAR_…` |
| `test/base/fake_auth_repository_test.dart` (antes `demo_auth_repository_test.dart`) | Mismos 4 casos del doble de autenticación, ahora con la cuenta `estudiante@unsaac.edu.pe` |
| `test/base/app_smoke_test.dart` | Construye `AppDependencies(...)` directamente (ya no existe `.demo()`) y verifica el flujo login → billetera |
| `test/acceptance/hito1_movements_bloc_test.dart`, `hito2_auth_router_test.dart`, `hito4_dashboard_test.dart`, `test/base/auth_bloc_test.dart`, `auth_password_reset_test.dart`, `profile_bloc_test.dart`, `profile_page_test.dart`, `in_memory_wallet_repository_test.dart` | Solo cambian imports y nombres de los dobles; los casos son los mismos |

Total: **141 pruebas** (118 previas + 23 nuevas), todas en verde.

## 8. Verificación ejecutada

Comandos ejecutados el 29/12/2026 sobre el árbol final del hito:

| Comando | Resultado |
|---|---|
| `flutter analyze --no-pub` | **0 errores, 0 advertencias**; quedan 21 avisos `info` de `deprecated_member_use` (todos sobre `package:flutter/material.dart`, ver §11). El código de salida es 1 porque `analyze` considera los `info` como «issues» |
| `flutter test --coverage` | **141 pruebas, todas en verde** (`00:21 +141: All tests passed!`), código de salida 0 |
| Cobertura de `lib/` (`coverage/lcov.info`) | **76,9 %** (LH 1375 / LF 1788), por encima del ≥70 % de `docs/checklist_publicacion.md` |
| `flutter build apk --debug` | APK generado en `build/app/outputs/flutter-apk/app-debug.apk`. Se compiló antes de las últimas pruebas; después solo se tocaron archivos de `test/`, que no entran en el APK |

Detalle de la cobertura por archivo (extracto de `coverage_summary.txt`):

- `movement.dart`, `wallet_summary.dart`: 100 %.
- `movements_bloc.dart`: 91 %; `dashboard_calculator.dart`: 100 %.
- Con margen de mejora: `firebase_storage_photo_uploader.dart` (0 %),
  `profile_error_mapper.dart` (15 %), `dashboard_data.dart` (50 %),
  `movements_event.dart` (38 %).

Nota sobre `flutter test`: las pruebas de widgets que montan `MovementsBloc`
real no deben cerrar el bloc en `tearDown` (`addTearDown(bloc.close)`), porque
`close()` espera a que termine el `emit.forEach` que escucha un stream vivo y
la prueba se queda colgada sin agotar el tiempo límite. En
`test/base/movement_form_page_test.dart` se documenta esa decisión.

## 9. Prerrequisitos manuales en la consola de Firebase

El código ya no necesita ninguna bandera de entorno, pero el proyecto
`wallet-unsaac-588ff` debe estar preparado una sola vez en
<https://console.firebase.google.com>:

1. **Authentication → Sign-in method**: habilitar **Correo electrónico/contraseña**
   (es el único proveedor que usa la aplicación).
2. **Firestore Database**: crear la base en modo producción si aún no existe y
   publicar las reglas del repositorio:
   `firebase deploy --only firestore:rules,storage:rules` (o pegando
   `firestore.rules` y `storage.rules` en la consola).
3. **Storage**: habilitar el *bucket* por defecto del proyecto. Sin él, la subida
   de foto de perfil falla con un error traducido a «No se pudo subir la foto…».
4. **Comprobación rápida**: registrar una cuenta desde la app, crear un
   movimiento, editar el perfil y subir una imagen; luego verificar en la consola
   que existen `users/{uid}` y `users/{uid}/transactions/{txId}`.

## 10. Archivos nuevos, modificados y eliminados

**Nuevos en `lib/`**

- `lib/core/widgets/startup_error_app.dart` (pantalla de error de arranque
  cuando Firebase no se puede inicializar)
- `lib/features/wallet/data/errors/wallet_error_mapper.dart`
- `lib/features/wallet/domain/errors/wallet_data_exception.dart` (ampliado con
  `WalletSessionException`)

**Nuevos en `test/`**

- `test/support/fakes/fake_auth_repository.dart`
- `test/support/fakes/in_memory_wallet_repository.dart`
- `test/support/fakes/in_memory_profile_repository.dart`
- `test/support/fakes/fake_weather_repository.dart`
- `test/base/fake_auth_repository_test.dart`
- `test/base/wallet_error_handling_test.dart`
- `test/base/firestore_profile_repository_test.dart`
- `test/base/movement_form_page_test.dart`
- `test/base/profile_error_mapper_test.dart`
- `test/base/firebase_bootstrap_test.dart`

**Eliminados**

- `lib/features/auth/data/repositories/demo_auth_repository.dart`
- `lib/features/wallet/data/repositories/in_memory_wallet_repository.dart`
- `lib/features/profile/data/repositories/in_memory_profile_repository.dart`
- `lib/features/weather/data/repositories/demo_weather_repository.dart`
- `test/base/demo_auth_repository_test.dart` (renombrado a
  `fake_auth_repository_test.dart`)

**Modificados (selección)**

- `lib/main.dart`, `lib/app.dart`, `lib/core/config/firebase_bootstrap.dart`,
  `lib/core/config/app_config.dart` (arranque solo con Firebase y pantalla de
  error de arranque), `lib/app_dependencies.dart` (ya no existe `.demo()`).
- `lib/features/wallet/**` (`movements_bloc.dart`,
  `firestore_wallet_repository.dart`, `wallet_repository.dart`,
  `wallet_data_exception.dart`).
- `lib/features/dashboard/domain/services/dashboard_calculator.dart`,
  `lib/features/dashboard/presentation/widgets/monthly_chart.dart`.
- `lib/features/auth/**`, `lib/features/profile/**`, `lib/features/weather/**`
  (comentarios y mensajes actualizados; ya no mencionan los repositorios demo).
- `android/app/src/main/AndroidManifest.xml`, `.gitignore`, `README.md`,
  `docs/ARQUITECTURA.md`, `docs/seguridad.md`,
  `docs/checklist_publicacion.md`.
- `android/app/google-services.json` y `lib/firebase_options.dart` se versionan
  a propósito: son identificadores públicos del cliente, no secretos (ver
  `docs/seguridad.md`).

## 11. Pendientes conocidos

- **Cobertura**: cumplida (76,9 % ≥ 70 %, ver §8). Los archivos que aún quedan
  bajos son `firebase_storage_photo_uploader.dart` (0 %),
  `profile_error_mapper.dart` (15 %), `dashboard_data.dart` (50 %) y
  `movements_event.dart` (38 %): son la siguiente mejora natural si se quiere
  superar el 80 %.
- **Firma de release**: falta `android/key.properties` y el keystore; sin ellos
  `flutter build appbundle --release` usa la firma debug, no apta para
  publicación.
- **Pruebas en dispositivo**: la verificación de este informe se hizo con
  `flutter test` y `flutter build apk --debug`; falta la prueba manual en un
  teléfono con el proyecto Firebase real (punto 9).
- **Avisos del SDK**: `flutter analyze` reporta 21 avisos `info` de
  `deprecated_member_use` porque `package:flutter/material.dart` está marcado
  como obsoleto en favor de `package:material_ui/material_ui.dart` en la
  versión de Flutter instalada (3.47); no son errores ni advertencias y no se
  tocaron para no cambiar el SDK fijado en el proyecto.



