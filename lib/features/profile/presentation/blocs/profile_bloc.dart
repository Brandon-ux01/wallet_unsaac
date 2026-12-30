import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/profile/data/errors/profile_error_mapper.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';
import 'package:wallet_unsaac/features/profile/domain/repositories/profile_repository.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_event.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_state.dart';

/// Bloc que gobierna el perfil editable del usuario.
///
/// Responsabilidades:
/// - crear el documento del perfil si no existe y escuchar sus cambios;
/// - guardar nombre y apellidos con validaciones;
/// - subir la foto a Cloud Storage y reflejar la vista previa;
/// - traducir errores a mensajes de `ProfileErrorMapper`.
///
/// No conoce `BuildContext`, widgets ni el SDK de Firebase: solo el contrato
/// `ProfileRepository`.
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({
    required ProfileRepository repository,
    required String uid,
    required String email,
  }) : _repository = repository,
       _uid = uid.trim(),
       _email = email.trim(),
       super(const ProfileInitial()) {
    on<ProfileStarted>(_onStarted);
    on<ProfileSaveRequested>(_onSaveRequested);
    on<ProfilePhotoSelected>(_onPhotoSelected);
  }

  /// Textos estables que la interfaz y las pruebas comparten.
  static const String savedMessage = 'Perfil actualizado correctamente.';
  static const String photoMessage = 'Foto de perfil actualizada.';
  static const String invalidNameMessage =
      'Ingresa tu nombre y tus apellidos (mínimo 2 letras cada uno).';

  final ProfileRepository _repository;
  final String _uid;
  final String _email;

  int _noticeId = 0;

  Future<void> _onStarted(
    ProfileStarted event,
    Emitter<ProfileState> emit,
  ) async {
    emit(const ProfileLoading());
    try {
      // El documento puede no existir todavía (primer ingreso tras el registro).
      // Si falla, el stream de abajo reporta el error real.
      try {
        await _repository.ensureProfile(uid: _uid, email: _email);
      } on Exception {
        // Se reintenta al guardar; el error de permisos o red lo emite el
        // propio stream de `watchProfile`.
      }
      await emit.forEach<UserProfile?>(
        _repository.watchProfile(_uid),
        onData: (profile) => ProfileReady(
          profile: profile ?? UserProfile(uid: _uid, email: _email),
        ),
        onError: (error, stack) =>
            ProfileFailure(ProfileErrorMapper.messageFor(error)),
      );
    } catch (error) {
      if (!emit.isDone) emit(ProfileFailure(ProfileErrorMapper.messageFor(error)));
    }
  }

  Future<void> _onSaveRequested(
    ProfileSaveRequested event,
    Emitter<ProfileState> emit,
  ) async {
    final current = _ready();
    if (current == null) return;

    final firstName = _cleanName(event.firstName);
    final lastName = _cleanName(event.lastName);
    if (firstName.length < ProfileLimits.minNameLength ||
        lastName.length < ProfileLimits.minNameLength) {
      emit(current.copyWith(notice: _notice(invalidNameMessage, isError: true)));
      return;
    }

    emit(current.copyWith(isSaving: true, notice: null));
    try {
      await _repository.updateProfile(
        uid: _uid,
        firstName: firstName,
        lastName: lastName,
      );
      _emitNotice(
        emit,
        current.copyWith(
          profile: current.profile.copyWith(
            firstName: firstName,
            lastName: lastName,
          ),
          isSaving: false,
          notice: _notice(savedMessage),
        ),
      );
    } on Exception catch (error) {
      _emitNotice(
        emit,
        current.copyWith(
          isSaving: false,
          notice: _notice(ProfileErrorMapper.messageFor(error), isError: true),
        ),
      );
    }
  }

  Future<void> _onPhotoSelected(
    ProfilePhotoSelected event,
    Emitter<ProfileState> emit,
  ) async {
    final current = _ready();
    if (current == null) return;

    if (event.bytes.isEmpty) {
      emit(
        current.copyWith(
          notice: _notice(ProfileErrorMessages.photo, isError: true),
        ),
      );
      return;
    }
    if (event.bytes.length > ProfileLimits.maxPhotoBytes) {
      emit(
        current.copyWith(
          notice: _notice(ProfileErrorMessages.photoTooLarge, isError: true),
        ),
      );
      return;
    }

    emit(
      current.copyWith(
        isUploadingPhoto: true,
        photoPreviewBytes: event.bytes,
        notice: null,
      ),
    );
    try {
      final url = await _repository.uploadProfilePhoto(
        uid: _uid,
        bytes: event.bytes,
        extension: event.extension,
      );
      _emitNotice(
        emit,
        current.copyWith(
          profile: current.profile.copyWith(photoUrl: url),
          isUploadingPhoto: false,
          photoPreviewBytes: null,
          notice: _notice(photoMessage),
        ),
      );
    } on Exception catch (error) {
      _emitNotice(
        emit,
        current.copyWith(
          isUploadingPhoto: false,
          photoPreviewBytes: null,
          notice: _notice(ProfileErrorMapper.messageFor(error), isError: true),
        ),
      );
    }
  }

  /// Estado listo vigente, o `null` si el perfil no terminó de cargar.
  ProfileReady? _ready() {
    final current = state;
    return current is ProfileReady ? current : null;
  }

  void _emitNotice(Emitter<ProfileState> emit, ProfileReady state) {
    if (emit.isDone) return;
    emit(state);
  }

  ProfileNotice _notice(String message, {bool isError = false}) {
    _noticeId += 1;
    return ProfileNotice(message: message, isError: isError, id: _noticeId);
  }

  static String _cleanName(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');
}
