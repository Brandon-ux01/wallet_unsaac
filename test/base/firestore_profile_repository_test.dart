import 'dart:typed_data';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/profile/data/errors/profile_error_mapper.dart';
import 'package:wallet_unsaac/features/profile/data/repositories/firestore_profile_repository.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';
import 'package:wallet_unsaac/features/profile/domain/errors/profile_exception.dart';

/// Perfil en Cloud Firestore sin red: `FakeFirebaseFirestore` para el documento
/// `users/{uid}` y un subidor falso para la foto.
void main() {
  const String uid = 'uid-ana';

  late FakeFirebaseFirestore firestore;
  late List<String> uploads;
  late FirestoreProfileRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    uploads = <String>[];
    repository = FirestoreProfileRepository(
      firestore: firestore,
      photoUploader:
          ({
            required String uid,
            required Uint8List bytes,
            required String extension,
          }) async {
            final path = 'users/$uid/profile/avatar.$extension';
            uploads.add(path);
            return 'https://storage.example/$path';
          },
    );
  });

  group('FirestoreProfileRepository · creación', () {
    test('ensureProfile crea el documento solo con el correo', () async {
      await repository.ensureProfile(uid: uid, email: 'ana@unsaac.edu.pe');

      final snapshot = await firestore.collection('users').doc(uid).get();
      expect(snapshot.exists, isTrue);
      expect(snapshot.data()?['email'], 'ana@unsaac.edu.pe');
      expect(snapshot.data()?['firstName'], isNull);
      expect(snapshot.data()?['lastName'], isNull);

      final profile = await repository.watchProfile(uid).first;
      expect(profile, const UserProfile(uid: uid, email: 'ana@unsaac.edu.pe'));
    });

    test('ensureProfile no pisa el nombre si el documento ya existe', () async {
      await repository.ensureProfile(uid: uid, email: 'ana@unsaac.edu.pe');
      await repository.updateProfile(
        uid: uid,
        firstName: 'Ana',
        lastName: 'Torres',
      );

      await repository.ensureProfile(uid: uid, email: 'ana@unsaac.edu.pe');

      final profile = await repository.watchProfile(uid).first;
      expect(profile?.firstName, 'Ana');
      expect(profile?.lastName, 'Torres');
    });

    test('ensureProfile sincroniza el correo cuando cambia', () async {
      await repository.ensureProfile(uid: uid, email: 'viejo@unsaac.edu.pe');
      await repository.ensureProfile(uid: uid, email: 'nuevo@unsaac.edu.pe');

      final profile = await repository.watchProfile(uid).first;
      expect(profile?.email, 'nuevo@unsaac.edu.pe');
    });

    test('watchProfile emite null si el documento no existe', () async {
      expect(await repository.watchProfile('uid-sin-perfil').first, isNull);
    });

    test('watchProfile con uid vacío emite ProfileException', () async {
      await expectLater(
        repository.watchProfile('   ').first,
        throwsA(
          isA<ProfileException>().having(
            (error) => error.message,
            'message',
            ProfileErrorMessages.noSession,
          ),
        ),
      );
    });
  });

  group('FirestoreProfileRepository · nombre', () {
    test('guarda nombre y apellidos normalizando espacios', () async {
      await repository.ensureProfile(uid: uid, email: 'ana@unsaac.edu.pe');

      await repository.updateProfile(
        uid: uid,
        firstName: '  Ana   María ',
        lastName: ' Torres  Quispe ',
      );

      final profile = await repository.watchProfile(uid).first;
      expect(profile?.firstName, 'Ana María');
      expect(profile?.lastName, 'Torres Quispe');
      expect(profile?.displayName, 'Ana María Torres Quispe');
      expect(profile?.initials, 'AT');
    });

    test('rechaza un nombre demasiado corto sin escribir', () async {
      await repository.ensureProfile(uid: uid, email: 'ana@unsaac.edu.pe');

      await expectLater(
        repository.updateProfile(uid: uid, firstName: 'A', lastName: 'Torres'),
        throwsA(
          isA<ProfileException>().having(
            (error) => error.message,
            'message',
            ProfileErrorMessages.invalidName,
          ),
        ),
      );

      final snapshot = await firestore.collection('users').doc(uid).get();
      expect(snapshot.data()?['firstName'], isNull);
    });

    test('rechaza un nombre de más de 60 caracteres', () async {
      await expectLater(
        repository.updateProfile(
          uid: uid,
          firstName: 'a' * (ProfileLimits.maxNameLength + 1),
          lastName: 'Torres',
        ),
        throwsA(
          isA<ProfileException>().having(
            (error) => error.message,
            'message',
            ProfileErrorMessages.nameTooLong,
          ),
        ),
      );
    });
  });

  group('FirestoreProfileRepository · foto', () {
    test('sube la imagen, guarda la URL y la devuelve', () async {
      await repository.ensureProfile(uid: uid, email: 'ana@unsaac.edu.pe');
      final bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);

      final url = await repository.uploadProfilePhoto(
        uid: uid,
        bytes: bytes,
        extension: 'png',
      );

      expect(url, 'https://storage.example/users/$uid/profile/avatar.png');
      expect(uploads, <String>['users/$uid/profile/avatar.png']);
      final profile = await repository.watchProfile(uid).first;
      expect(profile?.photoUrl, url);
      expect(profile?.hasPhoto, isTrue);
    });

    test('rechaza bytes vacíos sin tocar Storage', () async {
      await expectLater(
        repository.uploadProfilePhoto(
          uid: uid,
          bytes: Uint8List(0),
          extension: 'jpg',
        ),
        throwsA(
          isA<ProfileException>().having(
            (error) => error.message,
            'message',
            ProfileErrorMessages.photo,
          ),
        ),
      );
      expect(uploads, isEmpty);
    });

    test('rechaza una imagen mayor a 5 MB sin subirla', () async {
      final huge = Uint8List(ProfileLimits.maxPhotoBytes + 1);

      await expectLater(
        repository.uploadProfilePhoto(uid: uid, bytes: huge, extension: 'jpg'),
        throwsA(
          isA<ProfileException>().having(
            (error) => error.message,
            'message',
            ProfileErrorMessages.photoTooLarge,
          ),
        ),
      );
      expect(uploads, isEmpty);
    });

    test('sanea la extensión antes de armar la ruta', () async {
      final bytes = Uint8List.fromList(<int>[9, 9]);

      await repository.uploadProfilePhoto(
        uid: uid,
        bytes: bytes,
        extension: 'PNG',
      );
      await repository.uploadProfilePhoto(
        uid: uid,
        bytes: bytes,
        extension: '../exe!',
      );

      expect(uploads, <String>[
        'users/$uid/profile/avatar.png',
        'users/$uid/profile/avatar.jpg',
      ]);
    });
  });
}
