import 'package:material_ui/material_ui.dart';

import '../ajustes.dart';
import '../datos/repositorio.dart';
import '../datos/sesion.dart';
import '../logica/texto.dart';
import '../modelo/lista_compra.dart';
import '../version/actualizaciones.dart';
import '../voz/dictado.dart';
import 'compartir_pantalla.dart';
import 'comun.dart';
import 'lista_pantalla.dart';
import 'perfil_pantalla.dart';
import 'tema.dart';
import 'unirse_dialogo.dart';

/// "Mis listas".
class ListasPantalla extends StatefulWidget {
  const ListasPantalla({
    super.key,
    required this.sesion,
    required this.usuario,
    required this.dictado,
    required this.actualizaciones,
    required this.ajustes,
    required this.invitacion,
  });

  final Sesion sesion;
  final Usuario usuario;
  final Dictado dictado;
  final Actualizaciones actualizaciones;
  final Ajustes ajustes;

  /// Código de un enlace por atender; se vacía al hacerlo.
  final ValueNotifier<String?> invitacion;

  @override
  State<ListasPantalla> createState() => _ListasPantallaState();
}

class _ListasPantallaState extends State<ListasPantalla> {
  late final Repositorio _repo = widget.sesion.repositorio(widget.usuario);
  late final _listas = _repo.listas();

  String get _yo => widget.usuario.id;

  @override
  void initState() {
    super.initState();
    widget.invitacion.addListener(_atenderInvitacion);
    // Los diálogos no se pueden abrir hasta que la pantalla está montada.
    WidgetsBinding.instance.addPostFrameCallback((_) => _atenderInvitacion());
  }

  @override
  void dispose() {
    widget.invitacion.removeListener(_atenderInvitacion);
    super.dispose();
  }

  Future<void> _atenderInvitacion() async {
    final codigo = widget.invitacion.value;
    if (codigo == null || !mounted) return;
    widget.invitacion.value = null;
    // Solo para proponer el nombre: no merece la pena esperar más.
    final listas = await _repo
        .listas()
        .first
        .timeout(const Duration(seconds: 2))
        .catchError((Object _) => const <ListaCompra>[]);
    if (mounted) await _unirse(listas, codigo);
  }

  void _abrir(String id) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => ListaPantalla(
        repo: _repo,
        usuario: widget.usuario,
        dictado: widget.dictado,
        listaId: id,
      ),
    ),
  );

  Future<void> _crear() async {
    final nombre = await pedirNombre(
      context,
      titulo: 'Nueva lista',
      ejemplo: 'Mercadona, Casa...',
    );
    if (nombre == null || !mounted) return;
    final id = nuevoId();
    guardar(context, _repo.crearLista(id, nombre));
    _abrir(id);
  }

  Future<void> _unirse(List<ListaCompra> listas, [String? codigo]) async {
    final id = await showDialog<String>(
      context: context,
      builder: (_) => UnirseDialogo(
        repo: _repo,
        codigo: codigo,
        // El que ya se usa en otra lista o, si no, el de Google.
        nombre: nombreEnListas(listas, _yo) ?? widget.usuario.nombre ?? '',
      ),
    );
    if (id != null && mounted) _abrir(id);
  }

  void _compartir(ListaCompra lista) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => CompartirPantalla(
        repo: _repo,
        usuario: widget.usuario,
        listaId: lista.id,
      ),
    ),
  );

  Future<void> _salirDe(ListaCompra lista) async {
    if (!await confirmarSalida(context, lista) || !mounted) return;
    guardar(context, _repo.salirDeLista(lista.id));
  }

  Future<void> _renombrar(ListaCompra lista) async {
    final nombre = await pedirNombre(
      context,
      titulo: 'Cambiar nombre',
      ejemplo: 'Nombre de la lista',
      inicial: lista.nombre,
    );
    if (nombre == null || !mounted) return;
    guardar(context, _repo.renombrarLista(lista.id, nombre));
  }

  Future<void> _borrar(ListaCompra lista) async {
    final seguro = await confirmar(
      context,
      titulo: '¿Borrar "${lista.nombre}"?',
      texto: lista.miembros.length > 1
          ? 'Se borrará para todos los que la comparten, con sus productos. '
                'No se puede deshacer.'
          : 'Se borrarán también todos sus productos. No se puede deshacer.',
      accion: 'Borrar',
    );
    if (!seguro || !mounted) return;
    guardar(context, _repo.borrarLista(lista.id));
  }

  void _abrirPerfil() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PerfilPantalla(
        sesion: widget.sesion,
        usuario: widget.usuario,
        repo: _repo,
        ajustes: widget.ajustes,
        actualizaciones: widget.actualizaciones,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mis listas'),
      actions: [
        IconButton(
          tooltip: 'Perfil',
          onPressed: _abrirPerfil,
          icon: const Icon(Icons.account_circle_outlined),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _crear,
      icon: const Icon(Icons.add),
      label: const Text('Nueva lista'),
    ),
    body: StreamBuilder(
      stream: _listas,
      builder: (context, estado) {
        if (estado.hasError) return const Aviso.error();
        final listas = estado.data;
        if (listas == null) return const Cargando();
        if (listas.isEmpty) {
          return Aviso(
            icono: Icons.shopping_basket_outlined,
            titulo: 'Aún no tienes listas',
            texto: 'Crea la primera con el botón "Nueva lista".',
            accion: _botonUnirse(listas),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
          children: [
            for (final (i, lista) in listas.indexed)
              Card(
                color: ColorTarjeta.de(context, i).fondo,
                child: ListTile(
                  leading: const Icon(Icons.shopping_basket_outlined),
                  title: Text(lista.nombre),
                  subtitle: lista.miembros.length > 1
                      ? Text(
                          'Con ${[for (final m in lista.miembros)
                            if (m != _yo) lista.nombreDe(m)].join(', ')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                  onTap: () => _abrir(lista.id),
                  trailing: PopupMenuButton<void Function()>(
                    tooltip: 'Opciones de ${lista.nombre}',
                    onSelected: (accion) => accion(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: () => _compartir(lista),
                        child: const Text('Compartir'),
                      ),
                      PopupMenuItem(
                        value: () => _renombrar(lista),
                        child: const Text('Cambiar nombre'),
                      ),
                      if (lista.duenoId == _yo)
                        PopupMenuItem(
                          value: () => _borrar(lista),
                          child: const Text('Borrar'),
                        )
                      else
                        PopupMenuItem(
                          value: () => _salirDe(lista),
                          child: const Text('Salir de la lista'),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Center(child: _botonUnirse(listas)),
          ],
        );
      },
    ),
  );

  Widget _botonUnirse(List<ListaCompra> listas) => TextButton.icon(
    onPressed: () => _unirse(listas),
    icon: const Icon(Icons.group_add_outlined),
    label: const Text('Unirme a una lista'),
  );
}
