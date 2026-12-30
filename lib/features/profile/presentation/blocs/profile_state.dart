import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';

/// Centinela para distinguir "no cambiar" de "borrar" en `copyWith`.
const Object _unset = Object();

/// Aviso de una sola vez para la interfaz (éxito o error de una acción).
///
/// [id] se incrementa en cada aviso, de modo que dos mensajes iguales seguidos
/// se muestran las dos veces y un mismo aviso no se repite al reconstruir.
class ProfileNotice extends Equatable {
  const ProfileNotice({
    required this.message,
    this.isError = false,
    this.id = 0,
  });

  final String message;
  final bool isError;
  final int id;

  @override
  List<Object?> get props => [message, isError, id];
}

/// Estados que puede emitir el `ProfileBloc`.
sealed class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => const <Object?>[];
}

/// El perfil aún no comenzó a cargarse.
final class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

/// Se está leyendo el perfil o creando su documento inicial.
final class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

/// El perfil está disponible y hay una operación en curso.
final class ProfileReady extends ProfileState {
  const ProfileReady({
    required this.profile,
    this.isSaving = false,
    this.isUploadingPhoto = false,
    this.photoPreviewBytes,
    this.notice,
  });

  final UserProfile profile;

  /// Hay una escritura de nombre/apellidos en curso.
  final bool isSaving;

  /// Hay una subida de foto en curso.
  final bool isUploadingPhoto;

  /// Bytes de la imagen elegida: vista previa inmediata mientras se sube.
  final Uint8List? photoPreviewBytes;

  /// Último resultado de una acción, para mostrar un aviso una sola vez.
  final ProfileNotice? notice;

  ProfileReady copyWith({
    UserProfile? profile,
    bool? isSaving,
    bool? isUploadingPhoto,
    Object? photoPreviewBytes = _unset,
    Object? notice = _unset,
  }) {
    return ProfileReady(
      profile: profile ?? this.profile,
      isSaving: isSaving ?? this.isSaving,
      isUploadingPhoto: isUploadingPhoto ?? this.isUploadingPhoto,
      photoPreviewBytes: identical(photoPreviewBytes, _unset)
          ? this.photoPreviewBytes
          : photoPreviewBytes as Uint8List?,
      notice: identical(notice, _unset)
          ? this.notice
          : notice as ProfileNotice?,
    );
  }

  @override
  List<Object?> get props => [
    profile,
    isSaving,
    isUploadingPhoto,
    photoPreviewBytes,
    notice,
  ];
}

/// No se pudo cargar el perfil; [message] es apto para el usuario.
final class ProfileFailure extends ProfileState {
  const ProfileFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
