import 'package:firebase_auth/firebase_auth.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/profile/domain/repositories/profile_repository.dart';

/// Adaptador de autenticación con Firebase Authentication.
///
/// No traduce ni oculta errores: deja que [FirebaseAuthException] llegue al
/// bloc, que lo convierte en un mensaje con [AuthErrorMapper]. Los métodos de
/// escritura devuelven la entidad de dominio [AppUser], nunca el `User` de
/// Firebase.
///
/// Además coordina el documento `users/{uid}` del perfil: lo crea al registrarse
/// o al primer inicio de sesión (solo con el correo, sin movimientos falsos) y
/// pide la verificación del correo. Esas tareas son "mejor esfuerzo": si fallan
/// por red, la sesión sigue activa y el perfil se reintenta al abrirlo.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, ProfileRepository? profiles})
    : _auth = auth ?? FirebaseAuth.instance,
      _profiles = profiles;

  final FirebaseAuth _auth;
  final ProfileRepository? _profiles;

  @override
  AppUser? get currentUser => _toDomain(_auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() =>
      _auth.authStateChanges().map(_toDomain);

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = _requireUser(credential.user);
    await _ensureProfile(user);
    return user;
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = _requireUser(credential.user);
    await _ensureProfile(user);
    await _sendVerificationEmail(credential.user);
    return user;
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      // No se revela si el correo está registrado.
      if (error.code == 'user-not-found') return;
      rethrow;
    }
  }

  /// Crea el documento del perfil si aún no existe. Nunca inventa movimientos.
  Future<void> _ensureProfile(AppUser user) async {
    final profiles = _profiles;
    if (profiles == null) return;
    try {
      await profiles.ensureProfile(uid: user.uid, email: user.email);
    } on Exception {
      // La sesión sigue activa; el perfil se reintenta al abrir la pestaña.
    }
  }

  Future<void> _sendVerificationEmail(User? user) async {
    if (user == null || user.emailVerified) return;
    try {
      await user.sendEmailVerification();
    } on Exception {
      // Si el envío falla, el usuario puede seguir usando la aplicación.
    }
  }

  static AppUser? _toDomain(User? user) {
    if (user == null) return null;
    return AppUser(uid: user.uid, email: user.email ?? '');
  }

  static AppUser _requireUser(User? user) {
    final mapped = _toDomain(user);
    if (mapped == null) {
      throw StateError('Firebase no devolvió un usuario autenticado.');
    }
    return mapped;
  }
}
