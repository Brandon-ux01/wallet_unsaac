import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wallet_unsaac/core/config/app_config.dart';
import 'package:wallet_unsaac/core/router/app_routes.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth_state.dart';
import 'package:wallet_unsaac/features/profile/domain/entities/user_profile.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_event.dart';
import 'package:wallet_unsaac/features/profile/presentation/blocs/profile_state.dart';

/// Perfil del usuario: foto, nombres editables, tema y cierre de sesión.
///
/// El correo y el UID son de solo lectura: los administra Authentication. El
/// nombre y la foto viven en el documento `users/{uid}` (Firestore) y en
/// `users/{uid}/profile/...` (Cloud Storage), gobernados por [ProfileBloc].
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  late final TextEditingController _emailController;

  /// `true` cuando los campos ya se llenaron con el perfil cargado.
  ///
  /// Se llenan una sola vez para no borrar lo que el usuario está escribiendo
  /// si el stream emite otra instantánea.
  bool _seeded = false;

  /// Evita abrir dos veces la galería por un doble toque.
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthBloc>().state;
    _emailController = TextEditingController(
      text: auth is AuthAuthenticated ? auth.user.email : '',
    );
    // El bloc se crea al iniciar sesión, así que el perfil puede estar listo
    // antes de abrir esta pantalla y el listener no recibiría esa emisión:
    // se siembran los campos con el estado vigente.
    final profileState = context.read<ProfileBloc>().state;
    if (profileState is ProfileReady) {
      _seed(profileState.profile);
      _seeded = true;
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _seed(UserProfile profile) {
    final firstName = profile.firstName;
    final lastName = profile.lastName;
    if (_firstNameController.text != firstName) {
      _firstNameController.text = firstName;
    }
    if (_lastNameController.text != lastName) {
      _lastNameController.text = lastName;
    }
    if (profile.email.isNotEmpty && _emailController.text != profile.email) {
      _emailController.text = profile.email;
    }
  }

  void _save() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<ProfileBloc>().add(
      ProfileSaveRequested(
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
      ),
    );
  }

  /// Abre la galería, comprime la imagen y la envía al bloc para subirla.
  Future<void> _pickPhoto() async {
    if (_picking) return;
    _picking = true;
    final bloc = context.read<ProfileBloc>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      bloc.add(
        ProfilePhotoSelected(bytes: bytes, extension: _extensionOf(file.name)),
      );
    } on PlatformException {
      _showGalleryError(messenger);
    } on Exception {
      _showGalleryError(messenger);
    } finally {
      _picking = false;
    }
  }

  void _showGalleryError(ScaffoldMessengerState messenger) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir la galería. Inténtalo de nuevo.'),
        ),
      );
  }

  /// Extensión de la imagen, restringida a formatos que acepta Storage.
  static String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return 'jpg';
    final extension = name.substring(dot + 1).toLowerCase();
    const allowed = <String>{'jpg', 'jpeg', 'png', 'webp', 'gif'};
    return allowed.contains(extension) ? extension : 'jpg';
  }

  String? _validateName(String? value, {required String label}) {
    final name = (value ?? '').trim();
    if (name.length < ProfileLimits.minNameLength) {
      return 'Ingresa tus $label (mínimo ${ProfileLimits.minNameLength} letras).';
    }
    if (name.length > ProfileLimits.maxNameLength) {
      return 'Máximo ${ProfileLimits.maxNameLength} caracteres.';
    }
    return null;
  }

  void _showSnack(BuildContext context, String message, {bool isError = false}) {
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? scheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current is AuthUnauthenticated || current is AuthFailure,
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          context.go(AppRoutes.login);
        } else if (state is AuthFailure) {
          _showSnack(context, state.message, isError: true);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Perfil')),
        body: BlocConsumer<ProfileBloc, ProfileState>(
          listenWhen: (previous, current) {
            if (current is ProfileFailure) return true;
            if (current is! ProfileReady) return false;
            // La primera carga llena los campos; después solo interesan los
            // avisos nuevos (id distinto) para no repetir el mismo snackbar.
            if (!_seeded) return true;
            final previousNotice = previous is ProfileReady
                ? previous.notice
                : null;
            return current.notice != null && current.notice != previousNotice;
          },
          listener: (context, state) {
            if (state is ProfileFailure) {
              _showSnack(context, state.message, isError: true);
              return;
            }
            if (state is! ProfileReady) return;
            if (!_seeded) {
              _seed(state.profile);
              _seeded = true;
            }
            final notice = state.notice;
            if (notice == null) return;
            if (notice.message == ProfileBloc.savedMessage) {
              // Refleja el texto ya normalizado (sin espacios sobrantes).
              _seed(state.profile);
            }
            _showSnack(context, notice.message, isError: notice.isError);
          },
          builder: (context, state) {
            final ready = state is ProfileReady ? state : null;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _ProfileHeaderCard(
                  profile: ready?.profile,
                  previewBytes: ready?.photoPreviewBytes,
                  uploading: ready?.isUploadingPhoto ?? false,
                  onChangePhoto: ready == null ? null : _pickPhoto,
                ),
                const SizedBox(height: 18),
                switch (state) {
                  ProfileInitial() || ProfileLoading() =>
                    const _ProfileStatusCard.loading(),
                  ProfileFailure(:final message) => _ProfileStatusCard.failure(
                    message: message,
                    onRetry: () => context.read<ProfileBloc>().add(
                      const ProfileStarted(),
                    ),
                  ),
                  ProfileReady() => _buildForm(context, state),
                },
                const SizedBox(height: 18),
                _sectionTitle(context, 'Apariencia'),
                const SizedBox(height: 8),
                Card(
                  child: BlocBuilder<ThemeCubit, ThemeMode>(
                    builder: (context, mode) {
                      return SwitchListTile(
                        title: const Text('Tema oscuro'),
                        subtitle: const Text(
                          'Se aplica a toda la aplicación.',
                        ),
                        secondary: const Icon(Icons.dark_mode_outlined),
                        value: mode == ThemeMode.dark,
                        onChanged: (enabled) =>
                            context.read<ThemeCubit>().setMode(
                              enabled ? ThemeMode.dark : ThemeMode.light,
                            ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                _sectionTitle(context, 'Aplicación'),
                const SizedBox(height: 8),
                const _AppInfoCard(),
                const SizedBox(height: 22),
                FilledButton.tonalIcon(
                  key: const ValueKey('sign-out'),
                  onPressed: () => context.read<AuthBloc>().add(
                    const AuthSignOutRequested(),
                  ),
                  icon: const Icon(Icons.logout),
                  label: const Text('Cerrar sesión'),
                ),
                const SizedBox(height: 10),
                Text(
                  'Wallet UNSAAC · Desarrollo de Software II (IF616BIN) · '
                  'UNSAAC',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Formulario de nombres y apellidos, con el correo de solo lectura.
  Widget _buildForm(BuildContext context, ProfileReady state) {
    final theme = Theme.of(context);
    final busy = state.isSaving || state.isUploadingPhoto;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(context, 'Datos personales'),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const ValueKey('profile-first-name'),
                    controller: _firstNameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    maxLength: ProfileLimits.maxNameLength,
                    decoration: const InputDecoration(
                      labelText: 'Nombres',
                      prefixIcon: Icon(Icons.badge_outlined),
                      counterText: '',
                    ),
                    validator: (value) =>
                        _validateName(value, label: 'nombres'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('profile-last-name'),
                    controller: _lastNameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    maxLength: ProfileLimits.maxNameLength,
                    onFieldSubmitted: (_) => _save(),
                    decoration: const InputDecoration(
                      labelText: 'Apellidos',
                      prefixIcon: Icon(Icons.family_restroom_outlined),
                      counterText: '',
                    ),
                    validator: (value) =>
                        _validateName(value, label: 'apellidos'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('profile-email'),
                    controller: _emailController,
                    readOnly: true,
                    enableInteractiveSelection: false,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                      helperText: 'Lo administra tu cuenta de Firebase.',
                      prefixIcon: Icon(Icons.alternate_email),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    key: const ValueKey('profile-save'),
                    onPressed: busy ? null : _save,
                    icon: state.isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(
                      state.isSaving ? 'Guardando…' : 'Guardar cambios',
                    ),
                  ),
                  if (state.isUploadingPhoto) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Subiendo tu foto de perfil…',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Widget _sectionTitle(BuildContext context, String text) {
  return Text(
    text,
    style: Theme.of(
      context,
    ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
  );
}

/// Encabezado con la foto, el nombre para mostrar, el correo y el UID.
class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.profile,
    this.previewBytes,
    this.uploading = false,
    this.onChangePhoto,
  });

  final UserProfile? profile;
  final Uint8List? previewBytes;
  final bool uploading;
  final VoidCallback? onChangePhoto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = context.select<AuthBloc, ({String uid, String email})>(
      (bloc) {
        final state = bloc.state;
        return state is AuthAuthenticated
            ? (uid: state.user.uid, email: state.user.email)
            : (uid: '', email: '');
      },
    );
    final storedEmail = profile?.email ?? '';
    final email = storedEmail.isNotEmpty ? storedEmail : session.email;
    final title = profile?.displayName ?? email;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _ProfileAvatar(
                  profile: profile,
                  previewBytes: previewBytes,
                  uploading: uploading,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.isEmpty ? 'Tu perfil' : title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(email, style: theme.textTheme.bodySmall),
                      const SizedBox(height: 2),
                      Text(
                        'UID: ${session.uid.isEmpty ? '—' : session.uid}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              key: const ValueKey('profile-change-photo'),
              onPressed: onChangePhoto == null || uploading
                  ? null
                  : onChangePhoto,
              icon: uploading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_camera_outlined),
              label: Text(uploading ? 'Subiendo foto…' : 'Cambiar foto'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Avatar circular: vista previa local, foto de Storage o iniciales.
class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.profile,
    this.previewBytes,
    this.uploading = false,
  });

  final UserProfile? profile;
  final Uint8List? previewBytes;
  final bool uploading;

  static const double _size = 92;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final preview = previewBytes;
    final photoUrl = profile?.photoUrl ?? '';

    Widget image;
    if (preview != null && preview.isNotEmpty) {
      image = Image.memory(
        preview,
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) => _initials(context),
      );
    } else if (photoUrl.trim().isNotEmpty) {
      image = Image.network(
        photoUrl,
        key: ValueKey<String>('profile-photo-$photoUrl'),
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _initials(context),
      );
    } else {
      image = _initials(context);
    }

    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipOval(
            child: ColoredBox(color: scheme.primaryContainer, child: image),
          ),
          if (uploading)
            ClipOval(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.38),
                child: const Center(
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _initials(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Text(
        profile?.initials ?? '?',
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          color: scheme.primary,
        ),
      ),
    );
  }
}

/// Tarjeta de carga o de error de la lectura del perfil.
class _ProfileStatusCard extends StatelessWidget {
  const _ProfileStatusCard.loading() : message = null, onRetry = null;

  const _ProfileStatusCard.failure({
    required this.message,
    required this.onRetry,
  });

  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = message;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: failure == null
            ? const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 14),
                  Expanded(child: Text('Cargando tu perfil…')),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(failure)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    key: const ValueKey('profile-retry'),
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Fuente de datos, clima y versión de la aplicación.
class _AppInfoCard extends StatelessWidget {
  const _AppInfoCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.storage_outlined),
            title: const Text('Fuente de datos'),
            subtitle: Text(
              AppConfig.useFirebase
                  ? 'Firebase Auth + Cloud Firestore + Storage (producción)'
                  : 'Modo demo local (repositorios en memoria)',
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.cloud_outlined),
            title: const Text('Clima'),
            subtitle: Text(
              AppConfig.useLiveWeather
                  ? 'Open-Meteo en vivo'
                  : 'Respaldo local de Cusco',
            ),
          ),
          const Divider(height: 1),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Versión'),
            subtitle: Text('2.0.0 (2) · Firebase'),
          ),
        ],
      ),
    );
  }
}
