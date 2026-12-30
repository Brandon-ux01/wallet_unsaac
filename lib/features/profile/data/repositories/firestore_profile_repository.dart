import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/profile/data/errors/profile_error_mapper.dart';
import 'package:wallet_unsaac/features/profile/data/mappers/profile_mapper.dart';
import 'package:wallet_unsaac/features/profile/data/services/firebase_storage_photo_uploader.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';
import 'package:wallet_unsaac/features/profile/domain/errors/profile_exception.dart';
import 'package:wallet_unsaac/features/profile/domain/repositories/profile_repository.dart';

/// Perfil del usuario en Cloud Firestore (`users/{uid}`) con la foto en
/// Firebase Storage (`users/{uid}/profile/...`).
///
/// La ruta del documento coincide con la de las reglas de seguridad: el uid
/// debe venir de la sesión autenticada. Un uid vacío se rechaza antes de tocar
/// la red para no escribir en una ruta inválida.
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({
    required FirebaseFirestore firestore,
    PhotoUploader? photoUploader,
  }) : _firestore = firestore,
       _uploadPhoto = photoUploader ?? FirebaseStoragePhotoUploader().upload;

  final FirebaseFirestore _firestore;
  final PhotoUploader _uploadPhoto;

  @override
  Stream<UserProfile?> watchProfile(String uid) {
    final DocumentReference<Map<String, dynamic>> ref;
    try {
      ref = _doc(uid);
    } on ProfileException catch (error) {
      return Stream<UserProfile?>.error(error);
    }
    return ref.snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return ProfileMapper.fromFirestore(snapshot.id, data);
    });
  }

  @override
  Future<void> ensureProfile({
    required String uid,
    required String email,
  }) async {
    final ref = _doc(uid);
    final snapshot = await ref.get();
    if (snapshot.exists) {
      // El correo lo administra Authentication: se mantiene al día sin tocar
      // los campos editables.
      final stored = snapshot.data()?['email']?.toString() ?? '';
      if (stored != email.trim()) {
        await ref.set(<String, Object?>{
          ...ProfileMapper.createPayload(email: email),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return;
    }
    await ref.set(<String, Object?>{
      ...ProfileMapper.createPayload(email: email),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateProfile({
    required String uid,
    required String firstName,
    required String lastName,
  }) async {
    final cleanFirst = _cleanName(firstName);
    final cleanLast = _cleanName(lastName);
    if (cleanFirst.length < ProfileLimits.minNameLength ||
        cleanLast.length < ProfileLimits.minNameLength) {
      throw const ProfileException(ProfileErrorMessages.invalidName);
    }
    if (cleanFirst.length > ProfileLimits.maxNameLength ||
        cleanLast.length > ProfileLimits.maxNameLength) {
      throw const ProfileException(ProfileErrorMessages.nameTooLong);
    }
    await _doc(uid).set(<String, Object?>{
      ...ProfileMapper.namePayload(firstName: cleanFirst, lastName: cleanLast),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<String> uploadProfilePhoto({
    required String uid,
    required Uint8List bytes,
    required String extension,
  }) async {
    if (bytes.isEmpty) {
      throw const ProfileException(ProfileErrorMessages.photo);
    }
    if (bytes.length > ProfileLimits.maxPhotoBytes) {
      throw const ProfileException(ProfileErrorMessages.photoTooLarge);
    }
    final cleanUid = _doc(uid).id;
    final url = await _uploadPhoto(
      uid: cleanUid,
      bytes: bytes,
      extension: _cleanExtension(extension),
    );
    await _doc(uid).set(<String, Object?>{
      ...ProfileMapper.photoPayload(url),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return url;
  }

  DocumentReference<Map<String, dynamic>> _doc(String uid) {
    final id = uid.trim();
    if (id.isEmpty) {
      throw const ProfileException(ProfileErrorMessages.noSession);
    }
    return _firestore.collection('users').doc(id);
  }

  static String _cleanName(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Formatos que acepta la app. Cualquier otra extensión cae a `jpg`.
  static const Set<String> _allowedExtensions = <String>{
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
  };

  /// Solo letras minúsculas y dígitos: evita rutas arbitrarias en Storage.
  ///
  /// Se compara contra [_allowedExtensions], de modo que un nombre como
  /// `../exe!` no termina guardado como `avatar.exe`: cae al valor por defecto.
  static String _cleanExtension(String extension) {
    final cleaned = extension
        .trim()
        .replaceAll(RegExp('[^a-zA-Z0-9]'), '')
        .toLowerCase();
    return _allowedExtensions.contains(cleaned) ? cleaned : 'jpg';
  }
}
