import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'repositorio.dart';
import 'repositorio_firebase.dart';
import 'sesion.dart';

class SesionFirebase implements Sesion {
  SesionFirebase(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  /// El paquete exige iniciarse una sola vez.
  Future<void>? _inicioGoogle;

  @override
  // También avisa al cambiar el nombre.
  Stream<Usuario?> get usuario => _auth.userChanges().map(
    (u) => u == null
        ? null
        : Usuario(id: u.uid, correo: u.email, nombre: u.displayName),
  );

  @override
  Future<void> entrar(String correo, String clave) => _traducir(
    () => _auth.signInWithEmailAndPassword(email: correo, password: clave),
  );

  @override
  Future<void> crearCuenta(String correo, String clave) => _traducir(
    () => _auth.createUserWithEmailAndPassword(email: correo, password: clave),
  );

  @override
  Future<void> entrarConGoogle() => _traducir(() async {
    final google = GoogleSignIn.instance;
    // En Android, el identificador sale de google-services.json.
    try {
      await (_inicioGoogle ??= google.initialize());
    } catch (_) {
      _inicioGoogle = null;
      rethrow;
    }
    final GoogleSignInAccount cuenta;
    try {
      cuenta = await google.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        // También llega así una firma sin registrar en Firebase.
        debugPrint('Google cancelado: ${error.description}');
        return;
      }
      rethrow;
    }
    await _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: cuenta.authentication.idToken),
    );
  });

  @override
  Future<void> cambiarNombre(String nombre) =>
      _traducir(() => _auth.currentUser!.updateDisplayName(nombre));

  @override
  Future<void> recuperarClave(String correo) => _traducir(() async {
    await _auth.setLanguageCode('es');
    try {
      await _auth.sendPasswordResetEmail(email: correo);
    } on FirebaseAuthException catch (error) {
      // No se revela si el correo tiene cuenta.
      if (error.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> salir() => _traducir(() async {
    await _auth.signOut();
    // Para que la próxima vez se pueda elegir otra cuenta de Google.
    try {
      await (_inicioGoogle ??= GoogleSignIn.instance.initialize());
      await GoogleSignIn.instance.signOut();
    } catch (error) {
      _inicioGoogle = null;
      debugPrint('No se ha podido salir de Google: $error');
    }
  });

  @override
  Repositorio repositorio(Usuario usuario) =>
      RepositorioFirebase(_db, usuario.id);

  static Future<void> _traducir(Future<void> Function() accion) async {
    try {
      await accion();
    } on FirebaseAuthException catch (error) {
      debugPrint('Fallo de la cuenta: ${error.code}');
      throw falloDeFirebase(error.code);
    } catch (error) {
      debugPrint('Fallo de la cuenta: $error');
      throw FalloSesion.otro;
    }
  }
}

FalloSesion falloDeFirebase(String codigo) => switch (codigo) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' ||
  'INVALID_LOGIN_CREDENTIALS' => FalloSesion.datosIncorrectos,
  'invalid-email' => FalloSesion.correoNoValido,
  'email-already-in-use' ||
  'account-exists-with-different-credential' => FalloSesion.correoEnUso,
  'weak-password' ||
  'password-does-not-meet-requirements' => FalloSesion.claveDebil,
  'too-many-requests' => FalloSesion.demasiadosIntentos,
  'network-request-failed' => FalloSesion.sinConexion,
  'user-disabled' => FalloSesion.cuentaDesactivada,
  _ => FalloSesion.otro,
};
