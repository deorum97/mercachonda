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
}
