import 'package:material_ui/material_ui.dart';

import 'datos/repositorio.dart';
import 'pantallas/arranque.dart';

class MercachondaApp extends StatelessWidget {
  const MercachondaApp({super.key, required this.conectar});

  final Future<Repositorio> Function() conectar;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Mercachonda',
    debugShowCheckedModeBanner: false,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _tema(Brightness.light),
    darkTheme: _tema(Brightness.dark),
    home: Arranque(conectar: conectar),
  );

  static ThemeData _tema(Brightness brillo) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E7D4F),
      brightness: brillo,
    ),
  );
}
