import '../modelo/articulo.dart';
import '../modelo/lista_compra.dart';
import '../modelo/unidad.dart';
import 'texto.dart';

class Seccion {
  const Seccion(this.grupo, this.articulos);

  /// `null` para los artículos sin grupo.
  final Grupo? grupo;
  final List<Articulo> articulos;
}

class ListaOrganizada {
  const ListaOrganizada(this.pendientes, this.cogidos);

  final List<Seccion> pendientes;
  final List<Articulo> cogidos;
}

/// Reparte los pendientes por grupos y deja los cogidos aparte, al final.
///
/// Un artículo cuyo grupo ya no existe se trata como si no tuviera grupo; por
/// eso borrar un grupo no obliga a modificar sus artículos.
ListaOrganizada organizar(List<Grupo> grupos, List<Articulo> articulos) {
  final ordenados = [...articulos]..sort(_porCreacion);
  final ids = {for (final g in grupos) g.id};
  final porGrupo = <String?, List<Articulo>>{};
  final cogidos = <Articulo>[];
  for (final a in ordenados) {
    if (a.cogido) {
      cogidos.add(a);
    } else {
      final id = ids.contains(a.grupoId) ? a.grupoId : null;
      porGrupo.putIfAbsent(id, () => []).add(a);
    }
  }
  return ListaOrganizada([
    for (final g in grupos)
      if (porGrupo[g.id] case final lista?) Seccion(g, lista),
    if (porGrupo[null] case final lista?) Seccion(null, lista),
  ], cogidos);
}

/// Los que aún no tienen fecha del servidor son los más recientes.
int _porCreacion(Articulo a, Articulo b) {
  final (ca, cb) = (a.creado, b.creado);
  final fecha = switch ((ca, cb)) {
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
    (final x?, final y?) => x.compareTo(y),
  };
  return fecha != 0 ? fecha : a.id.compareTo(b.id);
}

/// Artículo que ya representa ese producto en la misma unidad, si lo hay.
Articulo? buscarRepetido(
  List<Articulo> articulos,
  String nombre,
  Unidad unidad,
) {
  final buscada = clave(nombre);
  for (final a in articulos) {
    if (a.unidad == unidad && clave(a.nombre) == buscada) return a;
  }
  return null;
}

Grupo? grupoPorNombre(List<Grupo> grupos, String? nombre) {
  if (nombre == null) return null;
  final buscada = clave(nombre);
  for (final g in grupos) {
    if (clave(g.nombre) == buscada) return g;
  }
  return null;
}
