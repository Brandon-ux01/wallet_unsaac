// ---------------------------------------------------------------------------
// CONFIGURACIÓN DE FIREBASE
//
// Este archivo tiene la misma forma que genera `flutterfire configure` y está
// versionado a propósito: solo contiene identificadores públicos del cliente
// (apiKey, appId, projectId), no secretos de servidor. La seguridad real la
// aplican `firestore.rules` y `storage.rules`.
//
// Proyecto: wallet-unsaac-588ff (app Android pe.edu.unsaac.wallet_unsaac).
//
// Si en un clon aparecen marcadores "REEMPLAZAR_...", la aplicación no
// arranca: muestra una pantalla de error que pide ejecutar
// `flutterfire configure`. No existe modo demo ni usuarios ficticios.
//
// Para regenerar la configuración:
//   1. flutterfire configure
//   2. Selecciona el proyecto y la plataforma android.
//   3. Este archivo y android/app/google-services.json se sobrescriben.
// ---------------------------------------------------------------------------
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

/// Configuración de Firebase por plataforma.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'Wallet UNSAAC se distribuye solo para Android. '
      'Plataforma detectada: $defaultTargetPlatform.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBwQ2CM1pY1ESHC5UW7MKK8SQ06wI02y8c',
    appId: '1:693128117503:android:16514a48ff0889b8c2a0ca',
    messagingSenderId: '693128117503',
    projectId: 'wallet-unsaac-588ff',
    storageBucket: 'wallet-unsaac-588ff.firebasestorage.app',
  );
}
