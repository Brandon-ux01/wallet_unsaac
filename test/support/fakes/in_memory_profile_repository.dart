import 'dart:async';
import 'dart:typed_data';

import 'package:wallet_unsaac/features/profile/data/errors/profile_error_mapper.dart';
import 'package:wallet_unsaac/features/profile/data/services/firebase_storage_photo_uploader.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';
import 'package:wallet_unsaac/features/profile/domain/errors/profile_exception.dart';
import 'package:wallet_unsaac/features/profile/domain/repositories/profile_repository.dart';

/// Doble de prueba de [ProfileRepository]: perfil en memoria.
///
/// Vive solo en `test/`: imita a `FirestoreProfileRepository` (el stream
/// notifica cada escritura y las validaciones son las mismas) para probar el
/// `ProfileBloc` y la pantalla sin credenciales ni red.
class InMemoryProfileRepository implements ProfileRepository {
  InMemoryProfileRepository({
    this.latency = const Duration(milliseconds: 200),
    PhotoUploader? photoUploader,
    List<UserProfile>? profiles,
  }) : _uploadPhoto = photoUploader ?? _placeholderUploader {
    for (final profile in profiles ?? const <UserProfile>[]) {
      _profiles[profile.uid] = profile;
    }
  }

  final Duration latency;
  final PhotoUploader _uploadPhoto;
  final Map<String, UserProfile> _profiles = <String, UserProfile>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// URL ficticia que usan las pruebas cuando no inyectan su propio subidor.
  /// Nunca se descarga: el avatar cae al respaldo de iniciales.
  static Future<String> _placeholderUploader({
    required String uid,
    required Uint8List bytes,
    required String extension,
  }) async =>
      'https://storage.invalid/users/$uid/profile/avatar.$extension';

  @override
  Stream<UserProfile?> watchProfile(String uid) {
    final id = uid.trim();
    // Igual que el repositorio de billetera: el estado vigente se encola al
    // escuchar y cada cambio posterior llega por el controlador broadcast.
    return Stream<UserProfile?>.multi((controller) {
      controller.add(_profiles[id]);
      final subscription = _changes.stream.listen(
        (_) => controller.add(_profiles[id]),
        onError: controller.addError,
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<void> ensureProfile({
    required String uid,
    required String email,
  }) async {
    final id = _requireUid(uid);
    await _simulateNetwork();
    final existing = _profiles[id];
    if (existing == null) {
      _profiles[id] = UserProfile(uid: id, email: email.trim());
      _emit();
      return;
    }
    if (existing.email != email.trim()) {
      _profiles[id] = existing.copyWith(email: email.trim());
      _emit();
    }
  }

  @override
  Future<void> updateProfile({
    required String uid,
    required String firstName,
    required String lastName,
  }) async {
    final id = _requireUid(uid);
    final cleanFirst = firstName.trim().replaceAll(RegExp(r'\s+'), ' ');
    final cleanLast = lastName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanFirst.length < ProfileLimits.minNameLength ||
        cleanLast.length < ProfileLimits.minNameLength) {
      throw const ProfileException(ProfileErrorMessages.invalidName);
    }
    if (cleanFirst.length > ProfileLimits.maxNameLength ||
        cleanLast.length > ProfileLimits.maxNameLength) {
      throw const ProfileException(ProfileErrorMessages.nameTooLong);
    }
    await _simulateNetwork();
    final current = _profiles[id] ?? UserProfile(uid: id, email: '');
    _profiles[id] = current.copyWith(
      firstName: cleanFirst,
      lastName: cleanLast,
    );
    _emit();
  }

  @override
  Future<String> uploadProfilePhoto({
    required String uid,
    required Uint8List bytes,
    required String extension,
  }) async {
    final id = _requireUid(uid);
    if (bytes.isEmpty) {
      throw const ProfileException(ProfileErrorMessages.photo);
    }
    if (bytes.length > ProfileLimits.maxPhotoBytes) {
      throw const ProfileException(ProfileErrorMessages.photoTooLarge);
    }
    await _simulateNetwork();
    final url = await _uploadPhoto(
      uid: id,
      bytes: bytes,
      extension: extension,
    );
    final current = _profiles[id] ?? UserProfile(uid: id, email: '');
    _profiles[id] = current.copyWith(photoUrl: url);
    _emit();
    return url;
  }

  /// Perfil vigente en memoria. Útil para inspeccionar el resultado en pruebas.
  UserProfile? profileOf(String uid) => _profiles[uid.trim()];

  /// Cierra el stream de cambios. El repositorio no se usa después.
  Future<void> dispose() => _changes.close();

  String _requireUid(String uid) {
    final id = uid.trim();
    if (id.isEmpty) throw const ProfileException(ProfileErrorMessages.noSession);
    return id;
  }

  Future<void> _simulateNetwork() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  void _emit() {
    if (!_changes.isClosed) _changes.add(null);
  }
}
