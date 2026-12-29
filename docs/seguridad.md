# Seguridad

## Controles implementados
- Firebase no se activa por defecto; demo disponible por configuración.
- UID de Firestore proviene del proveedor de sesión, no de parámetros UI.
- Reglas limitan lectura y escritura a `request.auth.uid == uid`.
- Mensajes de login no distinguen usuario inexistente, contraseña incorrecta o credencial inválida.
- HTTP no expone el body de respuesta al usuario y clasifica errores.
- `.gitignore` excluye archivos de credenciales, keystores, Firebase config y `.env`.

## Revisión OWASP MASVS
La preparación considera MASVS-STORAGE (no persistir secretos), MASVS-AUTH (autenticación y sesión), MASVS-NETWORK (errores de red y HTTPS del servicio) y MASVS-PLATFORM (permisos mínimos). Es una lista de controles a verificar, no una certificación MASVS.

No versionar `key.properties`, `google-services.json`, `.env` ni claves privadas.
