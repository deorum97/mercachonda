import 'invitacion.dart';

/// Apartado con nombre libre dentro de una lista: "Frutería", "Limpieza"...
class Grupo {
  const Grupo({required this.id, required this.nombre, required this.orden});

  final String id;
  final String nombre;
  final int orden;
}

/// El nombre que ya usa [usuarioId] en alguna de sus listas compartidas.
String? nombreEnListas(List<ListaCompra> listas, String usuarioId) =>
    listas.map((l) => l.nombres[usuarioId]).nonNulls.firstOrNull;

class ListaCompra {
  const ListaCompra({
    required this.id,
    required this.nombre,
    required this.duenoId,
    required this.miembros,
    this.nombres = const {},
    this.invitacion,
    this.grupos = const [],
    this.creado,
  });

  final String id;
  final String nombre;
  final String duenoId;
  final List<String> miembros;

  static const maximoNombreMiembro = 40;

  /// Cómo se llama cada miembro, por id. Falta en quien nunca ha compartido.
  final Map<String, String> nombres;

  String nombreDe(String miembro) => nombres[miembro] ?? 'Sin nombre';

  /// Última invitación creada; puede haber caducado.
  final Invitacion? invitacion;

  /// Ordenados por [Grupo.orden].
  final List<Grupo> grupos;
  final DateTime? creado;
}
