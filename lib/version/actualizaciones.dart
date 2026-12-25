import 'version.dart';

/// Versiones publicadas de la app.
abstract interface class Actualizaciones {
  Future<Version> instalada();

  /// Versiones posteriores a la instalada, de la más nueva a la más antigua.
  /// Vacía si está al día. Falla si no se puede consultar.
  Future<List<Publicada>> pendientes();

  /// Última versión que se decidió no instalar.
  Future<Version?> rechazada();
  Future<void> rechazar(Version version);

  /// Abre la página para descargar la última. `false` si no se ha podido.
  Future<bool> abrirDescarga();
}
