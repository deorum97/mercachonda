import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'sesion.dart';
import 'sesion_firebase.dart';

const _emulador = bool.fromEnvironment('EMULADOR');

/// En el emulador de Android, `localhost` se traduce solo a la dirección del
/// ordenador. En un móvil real hay que indicar la IP del ordenador.
const _hostEmulador = String.fromEnvironment(
  'HOST_EMULADOR',
  defaultValue: 'localhost',
);

/// La app se ha compilado sin los datos del proyecto de Firebase.
class FirebaseSinConfigurar implements Exception {}

/// Arranca Firebase. No necesita internet y se puede repetir si falla.
Future<Sesion> conectarFirebase() async {
  final app = _app ??= await _iniciar();
  final auth = FirebaseAuth.instanceFor(app: app);
  final db = FirebaseFirestore.instanceFor(app: app);
  if (_emulador && !_emuladorListo) {
    await auth.useAuthEmulator(_hostEmulador, 9099);
    db.useFirestoreEmulator(_hostEmulador, 8080);
    _emuladorListo = true;
  }
  return SesionFirebase(auth, db);
}

FirebaseApp? _app;
bool _emuladorListo = false;

Future<FirebaseApp> _iniciar() async {
  if (_emulador) {
    return Firebase.initializeApp(demoProjectId: 'demo-mercachonda');
  }
  try {
    return await Firebase.initializeApp();
  } catch (error) {
    debugPrint('Firebase no arranca: $error');
    throw FirebaseSinConfigurar();
  }
}
