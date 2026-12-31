import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferencias de este móvil. El valor es el modo claro u oscuro.
class Ajustes extends ValueNotifier<ThemeMode> {
  Ajustes([super.modo = ThemeMode.system]);

  static const _clave = 'modo';

  static Future<Ajustes> cargar() async {
    try {
      final datos = await SharedPreferences.getInstance();
      return Ajustes(
        ThemeMode.values.asNameMap()[datos.getString(_clave)] ??
            ThemeMode.system,
      );
    } catch (error) {
      debugPrint('No se han podido leer los ajustes: $error');
      return Ajustes();
    }
  }

  Future<void> cambiarModo(ThemeMode modo) async {
    value = modo;
    try {
      final datos = await SharedPreferences.getInstance();
      await datos.setString(_clave, modo.name);
    } catch (error) {
      debugPrint('No se ha podido guardar el modo: $error');
    }
  }

  static String _claveNombre(String usuarioId) => 'nombre_decidido_$usuarioId';

  /// Si ya ha elegido en este móvil cómo quiere que le vean.
  Future<bool> nombreDecidido(String usuarioId) async {
    try {
      final datos = await SharedPreferences.getInstance();
      return datos.getBool(_claveNombre(usuarioId)) ?? false;
    } catch (error) {
      debugPrint('No se han podido leer los ajustes: $error');
      return false;
    }
  }

  Future<void> decidirNombre(String usuarioId) async {
    try {
      final datos = await SharedPreferences.getInstance();
      await datos.setBool(_claveNombre(usuarioId), true);
    } catch (error) {
      debugPrint('No se ha podido guardar el ajuste: $error');
    }
  }

  static String _claveEncogidos(String listaId) => 'encogidos_$listaId';

  /// Grupos de la lista que se ven solo con su nombre.
  Future<Set<String>> encogidos(String listaId) async {
    try {
      final datos = await SharedPreferences.getInstance();
      return {...?datos.getStringList(_claveEncogidos(listaId))};
    } catch (error) {
      debugPrint('No se han podido leer los ajustes: $error');
      return {};
    }
  }

  Future<void> guardarEncogidos(String listaId, Set<String> grupos) async {
    try {
      final datos = await SharedPreferences.getInstance();
      await datos.setStringList(_claveEncogidos(listaId), [...grupos]);
    } catch (error) {
      debugPrint('No se ha podido guardar el ajuste: $error');
    }
  }
}
