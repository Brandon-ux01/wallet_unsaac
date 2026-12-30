# Seguridad

## Controles implementados
- Sin modo demo: la aplicación solo arranca con Firebase configurado; si falta,
  muestra una pantalla de error en lugar de datos ficticios.
- UID de Firestore proviene del proveedor de sesión, no de parámetros UI.
- Reglas limitan lectura y escritura a `request.auth.uid == uid`.
- La foto de perfil se sube solo a `users/{uid}/profile/…`, con extensión
  saneada a formatos de imagen y límite de 5 MB.
- Mensajes de login no distinguen usuario inexistente, contraseña incorrecta o credencial inválida.
- HTTP no expone el body de respuesta al usuario y clasifica errores.
- Errores de Firestore (`permission-denied`, `unavailable`, `not-found`) se
  traducen a mensajes en español: nunca se muestra el texto del SDK.
- `.gitignore` excluye credenciales y material de firma (`key.properties`,
  `*.jks`, `*.keystore`, `.env`). `lib/firebase_options.dart` y
  `android/app/google-services.json` sí se versionan porque solo contienen
  identificadores públicos del cliente; los secretos de servidor no viven aquí.

## Revisión OWASP MASVS
La preparación considera MASVS-STORAGE (no persistir secretos), MASVS-AUTH (autenticación y sesión), MASVS-NETWORK (errores de red y HTTPS del servicio) y MASVS-PLATFORM (permisos mínimos). Es una lista de controles a verificar, no una certificación MASVS.

No versionar `key.properties`, `google-services.json`, `.env` ni claves privadas.
