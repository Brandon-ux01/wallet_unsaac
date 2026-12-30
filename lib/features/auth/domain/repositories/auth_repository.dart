import 'package:wallet_unsaac/features/auth/domain/entities/app_user.dart';

/// Contrato de autenticación.
///
/// La presentación y el dominio dependen de esta interfaz, nunca de Firebase.
/// Hay dos implementaciones: [DemoAuthRepository] (modo local) y
/// [FirebaseAuthRepository] (producción). El bloc no sabe cuál está activa.
abstract interface class AuthRepository {
  /// Emite el usuario actual y cada cambio de sesión.
  ///
  /// Al suscribirse debe emitir el estado vigente (usuario o `null`) para que
  /// la aplicación pueda restaurar la sesión al arrancar.
  Stream<AppUser?> authStateChanges();

  /// Usuario autenticado en este instante, o `null`.
  AppUser? get currentUser;

  /// Inicia sesión con correo y contraseña.
  Future<AppUser> signIn({required String email, required String password});

  /// Crea una cuenta con correo y contraseña.
  Future<AppUser> signUp({required String email, required String password});

  /// Cierra la sesión actual.
  Future<void> signOut();

  /// Envía al correo indicado un enlace para restablecer la contraseña.
  ///
  /// No debe revelar si el correo está registrado: si la cuenta no existe, la
  /// operación termina sin error para no filtrar qué correos tienen cuenta.
  Future<void> sendPasswordResetEmail(String email);
}
