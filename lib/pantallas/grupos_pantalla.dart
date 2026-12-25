import 'package:material_ui/material_ui.dart';

import '../datos/repositorio.dart';
import '../logica/organizar.dart';
import '../logica/texto.dart';
import '../modelo/lista_compra.dart';
import 'comun.dart';

/// Crear, renombrar, ordenar y borrar los grupos de una lista.
class GruposPantalla extends StatefulWidget {
  const GruposPantalla({super.key, required this.repo, required this.listaId});

  final Repositorio repo;
  final String listaId;

  @override
  State<GruposPantalla> createState() => _GruposPantallaState();
}

class _GruposPantallaState extends State<GruposPantalla> {
  late final _lista = widget.repo.lista(widget.listaId);

  void _guardar(List<Grupo> grupos) =>
      guardar(context, widget.repo.guardarGrupos(widget.listaId, grupos));

  /// Crea un grupo o renombra [actual], sin permitir nombres repetidos.
  Future<void> _nombrar(List<Grupo> grupos, [Grupo? actual]) async {
    final nombre = await pedirNombre(
      context,
      titulo: actual == null ? 'Nuevo grupo' : 'Cambiar nombre',
      ejemplo: 'Frutería, Limpieza...',
      inicial: actual?.nombre ?? '',
      maximo: 40,
    );
    if (nombre == null || !mounted) return;
    final repetido = grupoPorNombre(grupos, nombre);
    if (repetido != null && repetido.id != actual?.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ya tienes el grupo "${repetido.nombre}".')),
      );
      return;
    }
    _guardar([
      Grupo(
        id: actual?.id ?? nuevoId(),
        nombre: nombre,
        orden: actual?.orden ?? (grupos.isEmpty ? 0 : grupos.last.orden + 1),
      ),
    ]);
  }

  void _mover(List<Grupo> grupos, int desde, int hasta) {
    final nuevos = [...grupos];
    nuevos.insert(hasta, nuevos.removeAt(desde));
    _guardar([
      for (final (i, g) in nuevos.indexed)
        Grupo(id: g.id, nombre: g.nombre, orden: i),
    ]);
  }

  Future<void> _borrar(Grupo grupo) async {
    final seguro = await confirmar(
      context,
      titulo: '¿Borrar "${grupo.nombre}"?',
      texto: 'Sus productos seguirán en la lista, en "Sin grupo".',
      accion: 'Borrar',
    );
    if (!seguro || !mounted) return;
    guardar(context, widget.repo.borrarGrupo(widget.listaId, grupo.id));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _lista,
    builder: (context, estado) {
      final grupos = estado.data?.grupos;
      return Scaffold(
        appBar: AppBar(title: const Text('Grupos')),
        floatingActionButton: grupos == null
            ? null
            : FloatingActionButton.extended(
                onPressed: () => _nombrar(grupos),
                icon: const Icon(Icons.add),
                label: const Text('Nuevo grupo'),
              ),
        body: switch (grupos) {
          _ when estado.hasError => const Aviso.error(),
          null when estado.connectionState == ConnectionState.active =>
            const Aviso.error(),
          null => const Cargando(),
          [] => const Aviso(
            icono: Icons.category_outlined,
            titulo: 'Sin grupos',
            texto:
                'Crea grupos como "Frutería" o "Limpieza" y ordénalos según '
                'recorres la tienda.',
          ),
          final grupos => ReorderableListView(
            padding: const EdgeInsets.only(bottom: 96),
            buildDefaultDragHandles: false,
            onReorderItem: (desde, hasta) => _mover(grupos, desde, hasta),
            children: [
              for (final (i, g) in grupos.indexed)
                ListTile(
                  key: ValueKey(g.id),
                  leading: ReorderableDragStartListener(
                    index: i,
                    child: const Icon(Icons.drag_handle),
                  ),
                  title: Text(g.nombre),
                  onTap: () => _nombrar(grupos, g),
                  trailing: IconButton(
                    tooltip: 'Borrar ${g.nombre}',
                    onPressed: () => _borrar(g),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
            ],
          ),
        },
      );
    },
  );
}
