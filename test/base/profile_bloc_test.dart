import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/profile/data/errors/profile_error_mapper.dart';
import 'package:wallet_unsaac/features/profile/data/repositories/in_memory_profile_repository.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';
import 'package:wallet_unsaac/features/profile/domain/errors/profile_exception.dart';
import 'package:wallet_unsaac/features/profile/domain/repositories/profile_repository.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_event.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_state.dart';

const String testUid = 'uid-ana';
const String testEmail = 'ana@unsaac.edu.pe';

void main() {
  group('ProfileBloc', () {
    late InMemoryProfileRepository repository;

    setUp(() {
      repository = InMemoryProfileRepository(latency: Duration.zero);
    });

    tearDown(() => repository.dispose());

    ProfileBloc buildBloc() =>
        ProfileBloc(repository: repository, uid: testUid, email: testEmail);

    blocTest<ProfileBloc, ProfileState>(
      'crea el documento del perfil y emite el estado listo',
      build: buildBloc,
      act: (bloc) => bloc.add(const ProfileStarted()),
      wait: const Duration(milliseconds: 50),
      expect: () => [
        const ProfileLoading(),
        isA<ProfileReady>()
            .having((state) => state.profile.uid, 'uid', testUid)
            .having((state) => state.profile.email, 'email', testEmail),
      ],
      verify: (_) {
        final profile = repository.profileOf(testUid);
        expect(profile, isNotNull);
        expect(profile!.hasName, isFalse);
        expect(profile.hasPhoto, isFalse);
      },
    );

    blocTest<ProfileBloc, ProfileState>(
      'rechaza nombres demasiado cortos sin escribir en el repositorio',
      build: buildBloc,
      seed: () => ProfileReady(
        profile: const UserProfile(uid: testUid, email: testEmail),
      ),
      act: (bloc) =>
          bloc.add(const ProfileSaveRequested(firstName: 'A', lastName: ' ')),
      expect: () => [
        isA<ProfileReady>()
            .having(
              (state) => state.notice?.message,
              'notice',
              ProfileBloc.invalidNameMessage,
            )
            .having((state) => state.notice?.isError, 'isError', isTrue),
      ],
      verify: (_) => expect(repository.profileOf(testUid), isNull),
    );

    blocTest<ProfileBloc, ProfileState>(
      'rechaza una imagen de más de 5 MB sin subirla',
      build: buildBloc,
      seed: () => ProfileReady(
        profile: const UserProfile(uid: testUid, email: testEmail),
      ),
      act: (bloc) => bloc.add(
        ProfilePhotoSelected(
          bytes: Uint8List(ProfileLimits.maxPhotoBytes + 1),
          extension: 'jpg',
        ),
      ),
      expect: () => [
        isA<ProfileReady>().having(
          (state) => state.notice?.message,
          'notice',
          ProfileErrorMessages.photoTooLarge,
        ),
      ],
      verify: (_) => expect(repository.profileOf(testUid), isNull),
    );

    blocTest<ProfileBloc, ProfileState>(
      'emite fallo legible cuando el stream del perfil falla',
      build: () => ProfileBloc(
        repository: _FailingProfileRepository(),
        uid: testUid,
        email: testEmail,
      ),
      act: (bloc) => bloc.add(const ProfileStarted()),
      expect: () => [
        const ProfileLoading(),
        const ProfileFailure(ProfileErrorMessages.network),
      ],
    );

    test('guarda nombre y apellidos normalizando los espacios', () async {
      final bloc = buildBloc();
      final states = <ProfileState>[];
      final subscription = bloc.stream.listen(states.add);

      bloc.add(const ProfileStarted());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      bloc.add(
        const ProfileSaveRequested(
          firstName: '  Ana   María ',
          lastName: ' Torres  Quispe ',
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));

      await subscription.cancel();
      await bloc.close();

      final profile = repository.profileOf(testUid);
      expect(profile?.firstName, 'Ana María');
      expect(profile?.lastName, 'Torres Quispe');
      expect(profile?.displayName, 'Ana María Torres Quispe');

      final ready = states.whereType<ProfileReady>().toList();
      expect(ready.any((state) => state.isSaving), isTrue);
      expect(
        ready.map((state) => state.notice?.message),
        contains(ProfileBloc.savedMessage),
      );
    });

    test('sube la foto y la guarda en el perfil', () async {
      final bloc = buildBloc();
      final states = <ProfileState>[];
      final subscription = bloc.stream.listen(states.add);

      bloc.add(const ProfileStarted());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final bytes = Uint8List.fromList(<int>[137, 80, 78, 71, 13, 10, 26, 10]);
      bloc.add(ProfilePhotoSelected(bytes: bytes, extension: 'png'));
      await Future<void>.delayed(const Duration(milliseconds: 30));

      await subscription.cancel();
      await bloc.close();

      final profile = repository.profileOf(testUid);
      expect(profile?.hasPhoto, isTrue);
      expect(profile?.photoUrl, contains('profile/avatar.png'));

      final ready = states.whereType<ProfileReady>().toList();
      expect(ready.any((state) => state.isUploadingPhoto), isTrue);
      expect(ready.any((state) => state.photoPreviewBytes != null), isTrue);
      expect(
        ready.map((state) => state.notice?.message),
        contains(ProfileBloc.photoMessage),
      );
    });

    test('no confirma la subida cuando la imagen llega vacía', () async {
      final bloc = buildBloc();
      final states = <ProfileState>[];
      final subscription = bloc.stream.listen(states.add);

      bloc.add(const ProfileStarted());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      bloc.add(ProfilePhotoSelected(bytes: Uint8List(0), extension: 'jpg'));
      await Future<void>.delayed(const Duration(milliseconds: 30));

      await subscription.cancel();
      await bloc.close();

      expect(repository.profileOf(testUid)?.hasPhoto, isFalse);
      final notices = states
          .whereType<ProfileReady>()
          .map((state) => state.notice)
          .whereType<ProfileNotice>()
          .toList();
      expect(notices, isNotEmpty);
      expect(notices.last.isError, isTrue);
      expect(notices.last.message, ProfileErrorMessages.photo);
    });
  });
}

/// Repositorio que falla en todas las operaciones.
class _FailingProfileRepository implements ProfileRepository {
  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream<UserProfile?>.error(
    const ProfileException(ProfileErrorMessages.network),
  );

  @override
  Future<void> ensureProfile({
    required String uid,
    required String email,
  }) async {}

  @override
  Future<void> updateProfile({
    required String uid,
    required String firstName,
    required String lastName,
  }) async {
    throw const ProfileException(ProfileErrorMessages.save);
  }

  @override
  Future<String> uploadProfilePhoto({
    required String uid,
    required Uint8List bytes,
    required String extension,
  }) async {
    throw const ProfileException(ProfileErrorMessages.photo);
  }
}
