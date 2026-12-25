import 'repositorio.dart';

class Usuario {
  const Usuario({required this.id, this.correo, this.nombre});

  final String id;
  final String? correo;
  final String? nombre;
}

enum FalloSesion implements Exception {
  /// No se distingue si falla el correo o la contraseña, para no revelar quién
  /// tiene cuenta.
  datosIncorrectos,
  correoNoValido,
  correoEnUso,
  claveDebil,
  demasiadosIntentos,
  sinConexion,
  cuentaDesactivada,
  otro,
}

/// Acceso a la cuenta. Los métodos lanzan [FalloSesion] si algo va mal.
///
/// Junto con [Repositorio] es la frontera con Firebase.
abstract interface class Sesion {
  /// Usuario actual y sus cambios; `null` si no ha entrado nadie. La sesión se
  /// conserva al cerrar la app y no necesita conexión.
  Stream<Usuario?> get usuario;

  Future<void> entrar(String correo, String clave);
  Future<void> crearCuenta(String correo, String clave);

  /// No hace nada si la persona cierra la ventana de Google.
  Future<void> entrarConGoogle();

  /// Nombre de la cuenta. Necesita conexión.
  Future<void> cambiarNombre(String nombre);

  /// Envía un correo para elegir otra contraseña.
  Future<void> recuperarClave(String correo);
  Future<void> salir();

  /// Datos del usuario indicado, que debe ser el actual.
  Repositorio repositorio(Usuario usuario);
}
