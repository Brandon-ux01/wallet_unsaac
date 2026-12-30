import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Intenciones que la interfaz envía al `ProfileBloc`.
sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Carga el perfil del usuario autenticado y se suscribe a sus cambios.
final class ProfileStarted extends ProfileEvent {
  const ProfileStarted();
}

/// Solicita guardar nombre y apellidos.
final class ProfileSaveRequested extends ProfileEvent {
  const ProfileSaveRequested({
    required this.firstName,
    required this.lastName,
  });

  final String firstName;
  final String lastName;

  @override
  List<Object?> get props => [firstName, lastName];
}

/// El usuario eligió una imagen nueva para su foto de perfil.
///
/// [bytes] ya está en memoria: la imagen se muestra como vista previa mientras
/// se sube a Cloud Storage.
final class ProfilePhotoSelected extends ProfileEvent {
  const ProfilePhotoSelected({required this.bytes, required this.extension});

  final Uint8List bytes;
  final String extension;

  @override
  List<Object?> get props => [bytes, extension];
}
