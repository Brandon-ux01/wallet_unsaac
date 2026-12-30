import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';

/// Pruebas de aceptación del Hito 5 — Reglas del perfil del usuario.
///
/// No sustituyen la verificación en el emulador o en Firebase Console, pero
/// detectan los descuidos más graves: un perfil legible por cualquiera, una
/// carpeta de Storage compartida entre usuarios o límites que no coinciden con
/// los del dominio (`ProfileLimits`).
void main() {
  String compact(String source) =>
      source.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  late String firestoreRules;
  late String storageRules;

  setUpAll(() {
    final firestore = File('firestore.rules');
    final storage = File('storage.rules');

    expect(
      firestore.existsSync(),
      isTrue,
      reason: 'Debe existir firestore.rules en la raíz del proyecto.',
    );
    expect(
      storage.existsSync(),
      isTrue,
      reason: 'Debe existir storage.rules en la raíz del proyecto.',
    );

    firestoreRules = compact(firestore.readAsStringSync());
    storageRules = compact(storage.readAsStringSync());
  });

  group('H5 · reglas de Firestore para el perfil', () {
    test('el documento users/{uid} solo lo lee y edita su dueño', () {
      expect(
        firestoreRules,
        contains('match /users/{uid} {'),
        reason: 'El perfil debe vivir en users/{uid}.',
      );
      expect(
        firestoreRules,
        contains('request.auth.uid == uid'),
        reason: 'Solo el dueño de la sesión puede tocar su perfil.',
      );
      expect(
        firestoreRules,
        contains('allow read: if request.auth != null'),
        reason: 'La lectura del perfil exige una sesión activa.',
      );
      expect(
        firestoreRules,
        contains('allow delete: if false;'),
        reason: 'El documento del perfil no se elimina desde la app.',
      );
    });

    test('solo se escriben los campos editables del perfil', () {
      expect(firestoreRules, contains('hasonly'));
      expect(firestoreRules, contains("'email'"));
      expect(firestoreRules, contains("'firstname'"));
      expect(firestoreRules, contains("'lastname'"));
      expect(firestoreRules, contains("'photourl'"));
      expect(
        firestoreRules,
        contains('<= ${ProfileLimits.maxNameLength}'),
        reason: 'El límite de las reglas debe coincidir con ProfileLimits.',
      );
    });

    test('no queda ninguna regla abierta en Firestore', () {
      expect(firestoreRules, isNot(contains('match /{document=**}')));
      expect(firestoreRules, isNot(contains('if true;')));
    });
  });

  group('H5 · reglas de Cloud Storage para la foto', () {
    test('la carpeta users/{uid}/profile solo la usa su dueño', () {
      expect(
        storageRules,
        contains('match /users/{uid}/profile/{file}'),
        reason: 'Las fotos viven en users/{uid}/profile/.',
      );
      expect(
        storageRules,
        contains('allow read: if request.auth != null && request.auth.uid == uid'),
        reason: 'Nadie más puede leer la foto del usuario.',
      );
      expect(
        storageRules,
        contains('allow write: if request.auth != null'),
        reason: 'La subida exige una sesión activa.',
      );
      expect(
        storageRules,
        contains('request.auth.uid == uid'),
        reason: 'Solo el dueño escribe en su carpeta.',
      );
    });

    test('solo se aceptan imágenes de menos de 5 MB', () {
      expect(
        storageRules,
        contains('request.resource.size < 5 * 1024 * 1024'),
        reason: 'El límite debe ser el mismo que ProfileLimits.maxPhotoBytes.',
      );
      expect(
        storageRules,
        contains("contenttype.matches('image/.*')"),
        reason: 'Solo se permiten imágenes.',
      );
      expect(
        ProfileLimits.maxPhotoBytes,
        5 * 1024 * 1024,
        reason: 'ProfileLimits debe reflejar el límite de storage.rules.',
      );
    });

    test('no queda ninguna regla abierta en Storage', () {
      expect(storageRules, isNot(contains('if true;')));
      expect(
        storageRules,
        isNot(contains('allow read, write: if request.auth != null;')),
        reason: 'La escritura no puede aceptar cualquier sesión o archivo.',
      );
    });
  });

  test('H5 · firebase.json declara las reglas de Storage', () {
    final config = compact(File('firebase.json').readAsStringSync());
    expect(config, contains('"storage"'));
    expect(config, contains('"rules": "storage.rules"'));
    expect(config, contains('"rules": "firestore.rules"'));
  });
}
