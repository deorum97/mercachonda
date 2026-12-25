import 'package:material_ui/material_ui.dart';

import 'datos/sesion.dart';
import 'pantallas/arranque.dart';
import 'pantallas/aviso_version.dart';
import 'version/actualizaciones.dart';
import 'voz/dictado.dart';

class MercachondaApp extends StatelessWidget {
  const MercachondaApp({
    super.key,
    required this.conectar,
    required this.dictado,
    required this.actualizaciones,
  });

  final Future<Sesion> Function() conectar;
  final Dictado dictado;
  final Actualizaciones actualizaciones;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mercachonda',
    debugShowCheckedModeBanner: false,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _tema(Brightness.light),
    darkTheme: _tema(Brightness.dark),
    home: AvisoVersion(
      actualizaciones: actualizaciones,
      child: Arranque(
        conectar: conectar,
        dictado: dictado,
        actualizaciones: actualizaciones,
      ),
    ),
  );

  static ThemeData _tema(Brightness brillo) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E7D4F),
      brightness: brillo,
    ),
  );
}
