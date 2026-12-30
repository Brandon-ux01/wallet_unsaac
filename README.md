# Wallet UNSAAC — Release Candidate 2.0.0+2

Aplicación Flutter de finanzas personales con arquitectura presentación → dominio ← datos, BLoC, GoRouter, repositorios demo/Firebase, Firestore, Open-Meteo y panel financiero.

## Requisitos
Flutter 3.44.9 / Dart 3.12.2 indicados en la guía; el proyecto requiere Dart `^3.12.0`.

## Ejecución demo
1. `flutter pub get`
2. Mantener `USE_FIREBASE=false` en configuración de ejecución.
3. `flutter run`

La demo no necesita credenciales Firebase.

## Ejecución con Firebase
1. `flutter pub get`
2. `flutter run --dart-define=USE_FIREBASE=true`
   - Requiere `lib/firebase_options.dart` generado con `flutterfire configure` y, en Android, `android/app/google-services.json` (el plugin `com.google.gms.google-services` ya está aplicado en `android/app/build.gradle.kts`).
   - Si `firebase_options.dart` aún tiene marcadores `REEMPLAZAR_...`, la aplicación se detiene con un `StateError` explicativo en lugar de fallar en tiempo de ejecución.
3. En la consola de Firebase (proyecto `wallet-unsaac-588ff`): habilitar **Authentication → Email/Password**, crear el bucket de **Storage** y desplegar las reglas con `firebase deploy --only firestore:rules,storage:rules`.

No subir credenciales ni `key.properties` al repositorio.

## Verificación
Ejecutar `flutter analyze`, `flutter test`, `flutter test --coverage` y `./tool/verificar_entrega.sh --coverage` en un entorno con SDK Flutter compatible. No se reportan resultados de comandos no ejecutados.

En Windows se incluyen `run_tests.ps1`, `run_checks.ps1` y `run_analyze.ps1` como atajos locales (escriben el resultado en `.txt` temporales); no forman parte de la aplicación y pueden borrarse antes de empaquetar.

## Release Android
Configurar `android/key.properties` a partir de `android/key.properties.example` y ejecutar `flutter build appbundle --release`. Si no hay archivo de firma, Gradle usa firma debug como respaldo; no distribuir ese artefacto.

## Funcionalidad
- BLoC de movimientos y actualización reactiva del resumen
- Restauración y control de sesión/rutas
- CRUD Firestore con reglas por UID
- Autenticación real con Firebase Auth: registro, inicio de sesión y **restablecimiento de contraseña** por correo
- Perfil editable del usuario: nombre y apellidos, foto en Cloud Storage y avatar con iniciales
- Consulta de clima Open-Meteo con retry y errores diferenciados
- Panel con filtros, agregación de gastos y saldo mensual
- Guías de seguridad, rendimiento y checklist en `docs/`

## Limitaciones
Las pruebas y cobertura deben ejecutarse localmente. La integración Firebase requiere configuración del proyecto (proveedor Email/Password, bucket de Storage y reglas desplegadas); el modo demo es el comportamiento inicial y usa repositorios en memoria.

---

# Informe de cambios — Hito 5: perfil de usuario y conexión real con Firebase

## 1. Resumen

En este hito la aplicación dejó de depender de credenciales de demostración para iniciar sesión y ganó un **perfil editable** persistido en la nube:

| Área | Antes | Ahora |
|---|---|---|
| Acceso | Pantalla de login con credenciales demo visibles | Solo cuentas reales de Firebase Authentication (el demo en memoria queda para pruebas) |
| Contraseña | Sin recuperación | Enlace **¿Olvidaste tu contraseña?** → correo de restablecimiento |
| Usuario | Solo `uid` y `email` en memoria | Documento `users/{uid}` en Firestore + foto en Cloud Storage |
| Seguridad | Reglas sin cubrir el perfil | Reglas por UID para `users/{uid}` y para `users/{uid}/profile/...` (≤ 5 MB, solo imágenes) |
| Verificación | — | **107 pruebas**, 0 errores en `flutter analyze` |

## 2. Conexión con Firebase

- **Proyecto**: `wallet-unsaac-588ff` (app Android `1:693128117503:android:16514a48ff0889b8c2a0ca`).
- **Configuración**: `lib/firebase_options.dart` generado con `flutterfire configure` y `android/app/google-services.json` presentes; el plugin `com.google.gms.google-services` 4.4.4 ya se aplica en `android/app/build.gradle.kts`.
- **Arranque defensivo** (`lib/core/config/firebase_bootstrap.dart`): `isConfigured` detecta si `firebase_options.dart` sigue con marcadores `REEMPLAZAR_...`; `initialize()` lanza un `StateError` legible en ese caso, de modo que un clon del repositorio sin credenciales sigue abriendo en modo demo.
- **Selección de modo** (`lib/app_dependencies.dart`): con `--dart-define=USE_FIREBASE=true` se construyen `FirestoreProfileRepository`, `FirebaseAuthRepository(profiles: ...)` y `FirestoreWalletRepository(uidProvider: ...)`; con `false` se usan los repositorios en memoria. Las pantallas y los blocs solo ven interfaces de dominio, así que el cambio de modo no los toca.
- **Dependencias nuevas** (`pubspec.yaml`): `firebase_storage 14.2.0` e `image_picker 1.2.4`. Las pruebas siguen usando `fake_cloud_firestore 4.5.0` (ya presente) para ejercitar el repositorio Firestore sin red.

## 3. Autenticación real y restablecimiento de contraseña

Contrato (`lib/features/auth/domain/repositories/auth_repository.dart`) ampliado con:

```dart
/// Envía al correo indicado un enlace para restablecer la contraseña.
/// No debe revelar si el correo está registrado.
Future<void> sendPasswordResetEmail(String email);
```

- `FirebaseAuthRepository`: llama a `sendPasswordResetEmail` y convierte `user-not-found` en una operación exitosa para no filtrar qué correos tienen cuenta. Al registrarse pide la verificación de correo; tanto esto como la creación de `users/{uid}` son "mejor esfuerzo": si fallan por red, la sesión sigue activa y el perfil se reintenta al abrirlo.
- `DemoAuthRepository`: imita los códigos de Firebase (`invalid-email`, `user-not-found`, ...), registra las solicitudes en `requestedPasswordResets` para las pruebas y mantiene los datos en memoria.
- `AuthBloc`: nuevo evento `AuthPasswordResetRequested({email})` y nuevo estado `AuthPasswordResetSent(email)` (solo confirma que la solicitud se aceptó). Los errores se traducen en `auth_error_mapper.dart`.
- `AuthPage`: enlace `ValueKey('auth-forgot-password')` con el texto **¿Olvidaste tu contraseña?**, que abre el diálogo *Restablecer contraseña* con los campos `auth-reset-email` y `auth-reset-submit`. Se eliminó la pista de credenciales demo que se mostraba en el formulario.

## 4. Perfil editable del usuario

Nueva feature `lib/features/profile/` con la misma arquitectura presentación → dominio ← datos:

**Dominio**
- `UserProfile` (Equatable): `uid`, `email` (solo lectura, lo administra Authentication), `firstName`, `lastName`, `photoUrl`; derivados `displayName`, `initials`, `hasName`, `hasPhoto`.
- `ProfileLimits`: `minNameLength = 2`, `maxNameLength = 60`, `maxPhotoBytes = 5 MB` (el mismo valor que `storage.rules` y que asegura la prueba de reglas).
- `ProfileRepository`: `watchProfile(uid)`, `ensureProfile({uid, email})`, `updateProfile({uid, firstName, lastName})`, `uploadProfilePhoto({uid, bytes, extension})`.
- `ProfileException` para errores de negocio con mensaje ya listo para el usuario.

**Datos**
- `FirestoreProfileRepository`: escucha `users/{uid}`, crea el documento si no existe (solo con el correo, nunca inventa movimientos), escribe nombre/apellidos y sube la foto mediante `FirebaseStoragePhotoUploader` (ruta `users/{uid}/profile/...`, devuelve la URL de descarga).
- `InMemoryProfileRepository`: versión demo/pruebas con latencia configurable.
- `ProfileMapper` y `ProfileErrorMapper` + `ProfileErrorMessages`: traducen códigos de Firestore/Storage (`permission-denied`, `unavailable`, `storage/unauthorized`, `storage/retry-limit-exceeded`, ...) a mensajes en español; nunca se muestra el mensaje crudo del SDK.

**Presentación**
- `ProfileBloc`: eventos `ProfileStarted`, `ProfileSaveRequested`, `ProfilePhotoSelected`; estados `ProfileInitial`, `ProfileLoading`, `ProfileReady` (con `isSaving`, `isUploadingPhoto`, `photoPreviewBytes` y `notice`) y `ProfileFailure`. `ProfileNotice` lleva un `id` incremental para que dos mensajes iguales seguidos se muestren las dos veces y uno viejo no se repita al reconstruir. Textos estables: `savedMessage`, `photoMessage`, `invalidNameMessage`.
- `ProfilePage` (pestaña *Perfil*): avatar con foto o iniciales, formulario de nombre y apellidos con validación, correo de solo lectura, cambio de tema y cierre de sesión. La foto se elige con `image_picker` (recorte 1024×1024, calidad 80) y se muestra como vista previa inmediata mientras se sube.
- La antigua `lib/features/auth/presentation/pages/profile_page.dart` se eliminó; `lib/core/router/app_router.dart` y `home_shell.dart` apuntan ahora a la nueva pantalla.

## 5. Reglas de seguridad

- `firestore.rules`: `users/{uid}` solo lo lee y edita su dueño (`request.auth.uid == uid`) y solo puede cambiar los campos editables del perfil; ninguna regla queda abierta.
- `storage.rules`: la carpeta `users/{uid}/profile/` solo la usa su dueño, acepta únicamente `image/*` y rechaza archivos de más de 5 MB.
- `firebase.json`: declara las reglas de Firestore y de Storage, más la configuración de emuladores y de FlutterFire.
- `test/acceptance/hito5_profile_rules_test.dart` verifica los textos de ambas reglas y que no quede ninguna regla abierta, de modo que un cambio en las reglas o en `ProfileLimits.maxPhotoBytes` rompe la suite.

## 6. Pruebas añadidas

| Archivo | Casos | Qué cubre |
|---|---|---|
| `test/base/profile_bloc_test.dart` | 7 | Crea el documento y emite `ProfileReady`, rechaza nombres demasiado cortos sin escribir, rechaza imágenes > 5 MB sin subir, fallo legible si el stream falla, guarda nombre/apellidos normalizando espacios, sube la foto y la guarda, no confirma la subida con bytes vacíos |
| `test/base/profile_page_test.dart` | 4 | Render del perfil, guardado desde el formulario, elección de foto y aviso cuando la galería no está disponible |
| `test/base/auth_password_reset_test.dart` | 2 | El repositorio demo registra el restablecimiento solo de cuentas registradas y rechaza un correo con formato inválido |
| `test/acceptance/hito5_profile_rules_test.dart` | 7 | Reglas de Firestore por UID y campos editables; reglas de Storage (dueño, imágenes, 5 MB); ausencia de reglas abiertas; `firebase.json` declara Storage |

## 7. Correcciones y decisiones técnicas destacadas

1. **Formulario vacío al abrir la pestaña**: el `ProfileBloc` se crea al iniciar sesión, así que el perfil podía estar `ProfileReady` antes de que la página se montara y el listener nunca recibía esa emisión. `ProfilePage.initState` siembra los controladores con el estado vigente y los llena una sola vez para no pisar lo que el usuario está escribiendo.
2. **Cierre de bloc en pruebas**: un `addTearDown(profile.close)` junto con el `emit.forEach` sobre un stream broadcast bloqueaba el cierre; las pruebas cierran el bloc de forma explícita y sin ese teardown.
3. **`pumpAndSettle` colgado**: los indicadores de progreso y animaciones del perfil no se asientan, así que las pruebas de widget usan `pump()` acotados.
4. **Prueba de galería no disponible**: el host de pruebas no tiene el plugin nativo de `image_picker`, así que la prueba instala un manejador simulado del canal `plugins.flutter.io/image_picker` que lanza `PlatformException('photo_access_denied')` y limpia el manejador en `addTearDown`. Así se ejerce realmente la rama del `SnackBar` de error.
5. **Nombres de prueba únicos**: se revisó que `profile_bloc_test.dart` no tenga títulos duplicados (7 casos distintos).

## 8. Verificación ejecutada

| Comprobación | Resultado |
|---|---|
| `flutter test` (suite completa) | **+107: All tests passed!** |
| `flutter test test/base/profile_page_test.dart` | 4/4 |
| `flutter analyze --no-pub` | 19 avisos, **todos `info · deprecated_member_use`** por `package:flutter/material.dart` (marca del SDK Flutter 3.47.0-0.0.pre instalado). 0 errores y 0 advertencias; nada introducido por este hito |
| `flutter run --dart-define=USE_FIREBASE=true -d emulator-5554` | Gradle `assembleDebug` correcto (232.6 s), APK instalado (4.4 s) y arrancado; pantalla de acceso visible y `logcat` con 0 entradas `E/flutter`, `FATAL`, `ApiException`, `PERMISSION_DENIED` o `FirebaseApp` |

**Lo que no se pudo verificar en este entorno**: el flujo completo con una cuenta real (registro → correo de verificación → subida de foto a Storage) porque el proyecto requiere habilitar el proveedor Email/Password y crear el bucket en la consola. La aplicación arranca y renderiza; la prueba de extremo a extremo con cuenta real queda pendiente.

## 9. Prerrequisitos manuales en la consola de Firebase

Estos pasos no se pueden hacer desde el repositorio y están anotados también en `docs/checklist_publicacion.md`:

1. **Authentication → Sign-in method → Email/Password: habilitado** (si no, registro, inicio de sesión y restablecimiento devuelven `operation-not-allowed`, ya traducido en `auth_error_mapper.dart`).
2. **Storage → Comenzar** para crear el bucket por defecto del proyecto.
3. `firebase deploy --only firestore:rules,storage:rules`.
4. Opcional: registrar el SHA-1 de depuración si más adelante se añade Google Sign-In (no hace falta para correo/contraseña).

## 10. Archivos nuevos y modificados

**Nuevos**

- `lib/features/profile/domain/{entities/user_profile.dart, repositories/profile_repository.dart, errors/profile_exception.dart}`
- `lib/features/profile/data/{repositories/firestore_profile_repository.dart, repositories/in_memory_profile_repository.dart, services/firebase_storage_photo_uploader.dart, mappers/profile_mapper.dart, errors/profile_error_mapper.dart}`
- `lib/features/profile/presentation/{blocs/profile_bloc.dart, blocs/profile_event.dart, blocs/profile_state.dart, pages/profile_page.dart}`
- `storage.rules`
- `test/base/profile_bloc_test.dart`, `test/base/profile_page_test.dart`, `test/base/auth_password_reset_test.dart`, `test/acceptance/hito5_profile_rules_test.dart`
- `run_tests.ps1`, `run_checks.ps1`, `run_analyze.ps1` (atajos locales de Windows, opcionales)

**Modificados**

- `lib/app.dart`, `lib/app_dependencies.dart`, `lib/core/router/app_router.dart`
- `lib/features/auth/domain/repositories/auth_repository.dart`
- `lib/features/auth/data/repositories/{firebase_auth_repository.dart, demo_auth_repository.dart, auth_error_mapper.dart}`
- `lib/features/auth/presentation/blocs/{auth_bloc.dart, auth_event.dart, auth_state.dart}`
- `lib/features/auth/presentation/pages/auth_page.dart`
- `lib/features/navigation/presentation/widgets/home_shell.dart`
- `firestore.rules`, `firebase.json`, `pubspec.yaml`, `pubspec.lock`, `docs/checklist_publicacion.md`

**Eliminado**

- `lib/features/auth/presentation/pages/profile_page.dart` (reemplazado por la pantalla de la feature de perfil)

## 11. Pendientes para cerrar la publicación

- [ ] Habilitar Email/Password y el bucket de Storage; desplegar reglas (sección 9).
- [ ] Prueba manual del flujo completo con una cuenta real en dispositivo/emulador.
- [ ] `flutter test --coverage` y revisar el objetivo ≥ 70 %.
- [ ] `android/key.properties` con la clave de firma y `flutter build appbundle --release`.
- [ ] Etiquetar la entrega `v2.0.0-rc2`.
- [ ] Borrar los `.ps1` de atajos y cualquier `.txt` temporal antes del empaquetado final.
