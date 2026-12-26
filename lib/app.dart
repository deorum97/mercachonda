import 'package:material_ui/material_ui.dart';

import 'ajustes.dart';
import 'datos/sesion.dart';
import 'pantallas/arranque.dart';
import 'pantallas/aviso_version.dart';
import 'pantallas/tema.dart';
import 'version/actualizaciones.dart';
import 'voz/dictado.dart';

class MercachondaApp extends StatelessWidget {
  const MercachondaApp({
    super.key,
    required this.conectar,
    required this.dictado,
    required this.actualizaciones,
    required this.ajustes,
    required this.invitaciones,
  });

  final Future<Sesion> Function() conectar;
  final Dictado dictado;
  final Actualizaciones actualizaciones;
  final Ajustes ajustes;

  /// Códigos de los enlaces con los que se abre la app.
  final Stream<String> invitaciones;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: ajustes,
    builder: (context, modo, inicio) => MaterialApp(
      title: 'Mercachonda',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: crearTema(Brightness.light),
      darkTheme: crearTema(Brightness.dark),
      themeMode: modo,
      home: inicio,
    ),
    child: AvisoVersion(
      actualizaciones: actualizaciones,
      child: Arranque(
        conectar: conectar,
        dictado: dictado,
        actualizaciones: actualizaciones,
        ajustes: ajustes,
        invitaciones: invitaciones,
      ),
    ),
  );
}
