import 'unidad.dart';

/// Producto que el usuario ya ha comprado alguna vez, con sus preferencias.
class Producto {
  const Producto({
    required this.nombre,
    required this.unidad,
    this.grupo,
    this.precio,
  });

  final String nombre;
  final Unidad unidad;

  /// Nombre del grupo, no su id: cada lista tiene sus propios grupos.
  final String? grupo;

  /// Céntimos por [Unidad.base].
  final int? precio;
}
