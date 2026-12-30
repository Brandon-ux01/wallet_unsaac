# Checklist de publicación RC 2.0.0+2

- [ ] `flutter pub get` sin errores
- [ ] `flutter analyze` sin issues
- [ ] `flutter test` y `flutter test --coverage`
- [ ] Revisar cobertura (objetivo ≥70%)
- [ ] Confirmar demo con `USE_FIREBASE=false`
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
