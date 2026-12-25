import 'unidad.dart';

/// Un producto apuntado en una lista concreta.
class Articulo {
  const Articulo({
    required this.id,
    required this.nombre,
    this.cantidad = 1,
    this.unidad = Unidad.unidad,
    this.grupoId,
    this.precio,
    this.cogido = false,
    this.anadidoPor,
    this.creado,
  });

  final String id;
  final String nombre;
  final double cantidad;
  final Unidad unidad;

  /// Grupo de la lista al que pertenece; `null` si no tiene.
  final String? grupoId;

  /// Céntimos por [Unidad.base]; `null` si no se ha puesto.
  final int? precio;
  final bool cogido;
  final String? anadidoPor;

  /// `null` mientras el servidor no ha confirmado la creación.
  final DateTime? creado;

  Articulo conCantidad(double cantidad) => Articulo(
    id: id,
    nombre: nombre,
    cantidad: cantidad,
    unidad: unidad,
    grupoId: grupoId,
    precio: precio,
    cogido: cogido,
    anadidoPor: anadidoPor,
    creado: creado,
  );
}
