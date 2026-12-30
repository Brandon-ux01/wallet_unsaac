# Checklist de publicación RC 2.0.0+2

- [x] `flutter pub get` sin errores
- [x] `flutter analyze` sin errores ni advertencias (quedan 21 avisos `info`
      `deprecated_member_use` de `package:flutter/material.dart`; ver README §11)
- [x] `flutter test` y `flutter test --coverage` (141 pruebas en verde)
- [x] Revisar cobertura (objetivo ≥70%): 76,9 % (LH 1375 / LF 1788)
- [ ] Confirmar que no existe modo demo: la app arranca solo con Firebase y los
      datos en memoria viven únicamente en `test/support/fakes/`
- [ ] Probar autenticación Firebase con proyecto de prueba
- [ ] Confirmar reglas Firestore por UID
- [ ] Habilitar Email/Password y el bucket de Storage en la consola de Firebase
- [ ] Desplegar reglas: `firebase deploy --only firestore:rules,storage:rules`
- [ ] Confirmar reglas de Storage: foto en `users/{uid}/` y máximo 5 MB
- [ ] Revisar permisos Android e INTERNET
- [ ] Configurar `android/key.properties` fuera de Git
- [ ] Construir AAB: `flutter build appbundle --release`
- [ ] Probar instalación, sesión, CRUD, clima, panel y logout
- [ ] Revisar que no existan tokens, claves ni datos personales en el paquete
- [ ] Etiquetar commit final `v2.0.0-rc2`
- [ ] Adjuntar informe, evidencias y enlace al repositorio

Nota: la firma debug de respaldo no es apta para distribución pública.
