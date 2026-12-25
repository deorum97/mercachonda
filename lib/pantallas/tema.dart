import 'package:material_ui/material_ui.dart';

/// Colores de una tarjeta: cada grupo y cada lista llevan los suyos.
class ColorTarjeta {
  const ColorTarjeta(this.fondo, this.titulo);

  final Color fondo;
  final Color titulo;

  static const claros = [
    ColorTarjeta(Color(0xFFD3F5C5), Color(0xFF256B1A)),
    ColorTarjeta(Color(0xFFFFE3A8), Color(0xFF855000)),
    ColorTarjeta(Color(0xFFC9E6FF), Color(0xFF125E9C)),
    ColorTarjeta(Color(0xFFFFD0DC), Color(0xFFA8234F)),
    ColorTarjeta(Color(0xFFE6DBFF), Color(0xFF5B2BC4)),
    ColorTarjeta(Color(0xFFC4F1EC), Color(0xFF0B6660)),
  ];

  static const oscuros = [
    ColorTarjeta(Color(0xFF1F3A1C), Color(0xFFA6E88F)),
    ColorTarjeta(Color(0xFF43310F), Color(0xFFFFD27A)),
    ColorTarjeta(Color(0xFF17334B), Color(0xFF9CD2FF)),
    ColorTarjeta(Color(0xFF47202E), Color(0xFFFFAEC2)),
    ColorTarjeta(Color(0xFF33265A), Color(0xFFCBB5FF)),
    ColorTarjeta(Color(0xFF123C3A), Color(0xFF8CE5DC)),
  ];

  /// Se repiten a partir del séptimo.
  static ColorTarjeta de(BuildContext context, int indice) {
    final colores = Theme.of(context).brightness == Brightness.dark
        ? oscuros
        : claros;
    return colores[indice % colores.length];
  }

  /// Para lo que no tiene grupo o ya está cogido.
  static ColorTarjeta neutro(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return ColorTarjeta(colores.surfaceContainerHigh, colores.onSurfaceVariant);
  }
}

ThemeData crearTema(Brightness brillo) {
  const fuente = 'Fredoka';
  final oscuro = brillo == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: const Color(0xFF6A35D9),
    brightness: brillo,
  );
  final colores = oscuro
      ? base.copyWith(
          surface: const Color(0xFF15131B),
          surfaceContainer: const Color(0xFF221E2D),
          surfaceContainerHigh: const Color(0xFF2A2734),
          onSurface: const Color(0xFFF2EFF7),
          onSurfaceVariant: const Color(0xFFCBC5D6),
        )
      : base.copyWith(
          primary: const Color(0xFF5B2BC4),
          surface: Colors.white,
          surfaceContainer: const Color(0xFFEFE8FF),
          surfaceContainerHigh: const Color(0xFFF0F0F3),
        );
  final redondo = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(24),
  );
  return ThemeData(
    colorScheme: colores,
    fontFamily: fuente,
    appBarTheme: AppBarTheme(
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: fuente,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: colores.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: colores.surfaceContainerHigh,
      clipBehavior: Clip.antiAlias,
      shape: redondo,
    ),
    checkboxTheme: const CheckboxThemeData(shape: CircleBorder()),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: colores.primary,
      foregroundColor: colores.onPrimary,
      shape: redondo,
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: TextStyle(
        fontFamily: fuente,
        fontSize: 17,
        color: colores.onSurface,
      ),
      subtitleTextStyle: TextStyle(
        fontFamily: fuente,
        fontSize: 14,
        color: colores.onSurfaceVariant,
      ),
      // Las cantidades, que por defecto salen muy pequeñas.
      leadingAndTrailingTextStyle: TextStyle(
        fontFamily: fuente,
        fontSize: 15,
        color: colores.onSurface,
      ),
    ),
  );
}
