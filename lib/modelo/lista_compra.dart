/// Apartado con nombre libre dentro de una lista: "Frutería", "Limpieza"...
class Grupo {
  const Grupo({required this.id, required this.nombre, required this.orden});

  final String id;
  final String nombre;
  final int orden;
}

class ListaCompra {
  const ListaCompra({
    required this.id,
    required this.nombre,
    required this.duenoId,
    required this.miembros,
    this.grupos = const [],
    this.creado,
  });

  final String id;
  final String nombre;
  final String duenoId;
  final List<String> miembros;

  /// Ordenados por [Grupo.orden].
  final List<Grupo> grupos;
  final DateTime? creado;
}
