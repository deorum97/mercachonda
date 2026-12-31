import 'package:material_ui/material_ui.dart';

import '../ajustes.dart';
import '../datos/nombre_propio.dart';
import '../datos/repositorio.dart';
import '../logica/cantidad.dart';
import '../logica/organizar.dart';
import '../logica/precio.dart';
import '../logica/texto.dart';
import '../modelo/articulo.dart';
import '../modelo/lista_compra.dart';
import '../modelo/producto.dart';
import '../voz/dictado.dart';
import 'barra_anadir.dart';
import 'compartir_pantalla.dart';
import 'comun.dart';
import 'editar_articulo.dart';
import 'fila_articulo.dart';
import 'grupos_pantalla.dart';
import 'tema.dart';
import 'voz_hoja.dart';

/// Contenido de una lista: pendientes por grupos y, al final, lo ya cogido.
class ListaPantalla extends StatefulWidget {
  const ListaPantalla({
    super.key,
    required this.repo,
    required this.nombre,
    required this.dictado,
    required this.ajustes,
    required this.listaId,
  });

  final Repositorio repo;
  final NombrePropio nombre;
  final Dictado dictado;
  final Ajustes ajustes;
  final String listaId;

  @override
  State<ListaPantalla> createState() => _ListaPantallaState();
}

class _ListaPantallaState extends State<ListaPantalla> {
  Repositorio get _repo => widget.repo;
  String get _listaId => widget.listaId;

  late final _lista = _repo.lista(_listaId);
  late final _articulos = _repo.articulos(_listaId);
  late final _productos = _repo.productos();

  /// Deslizados para borrar cuyo borrado aún no ha llegado por el `Stream`.
  /// Un `Dismissible` no puede volver a dibujarse después de descartarse.
  final _ocultos = <String>{};

  /// Avisos dentro de la zona de productos, para no tapar la barra de añadir.
  final _avisos = GlobalKey<ScaffoldMessengerState>();

  static const _sinGrupo = 'sin grupo';
  static const _cogido = 'cogido';

  /// Tarjetas de las que solo se ve el título.
  final _encogidos = <String>{};

  @override
  void initState() {
    super.initState();
    _leerEncogidos();
  }

  Future<void> _leerEncogidos() async {
    final guardados = await widget.ajustes.encogidos(_listaId);
    if (mounted) setState(() => _encogidos.addAll(guardados));
  }

  void _encoger(String tarjeta, bool encoger) {
    if (_encogidos.contains(tarjeta) == encoger) return;
    setState(
      () => encoger ? _encogidos.add(tarjeta) : _encogidos.remove(tarjeta),
    );
    widget.ajustes.guardarEncogidos(_listaId, _encogidos);
  }

  void _anadir(ListaCompra lista, List<Articulo> actuales, Articulo nuevo) {
    final repetido = buscarRepetido(actuales, nuevo.nombre, nuevo.unidad);
    // Si su grupo está encogido se abre, para que se vea lo añadido.
    final grupoId = nuevo.grupoId ?? repetido?.grupoId;
    final existe = lista.grupos.any((g) => g.id == grupoId);
    _encoger(existe ? grupoId! : _sinGrupo, false);
    if (repetido == null) {
      guardar(context, _repo.crearArticulos(_listaId, [nuevo]));
    } else {
      // Si sigue pendiente se suma; si ya se había cogido, se empieza de cero.
      final cantidad = repetido.cogido
          ? nuevo.cantidad
          : sumar(repetido.cantidad, nuevo.cantidad);
      _editar(
        lista,
        Articulo(
          id: repetido.id,
          nombre: repetido.nombre,
          cantidad: cantidad,
          unidad: repetido.unidad,
          grupoId: nuevo.grupoId ?? repetido.grupoId,
          precio: repetido.precio ?? nuevo.precio,
        ),
      );
      if (repetido.cogido) _marcar([repetido], false);
      return;
    }
    _recordar(lista, nuevo);
  }

  void _editar(ListaCompra lista, Articulo articulo) {
    guardar(context, _repo.editarArticulo(_listaId, articulo));
    _recordar(lista, articulo);
  }

  void _recordar(ListaCompra lista, Articulo a) {
    if (clave(a.nombre).isEmpty) return;
    final grupo = lista.grupos.where((g) => g.id == a.grupoId).firstOrNull;
    guardar(
      context,
      _repo.recordarProducto(
        Producto(
          nombre: a.nombre,
          unidad: a.unidad,
          grupo: grupo?.nombre,
          precio: a.precio,
        ),
      ),
    );
  }

  void _cambiarCantidad(Articulo a, double cantidad) =>
      guardar(context, _repo.editarArticulo(_listaId, a.conCantidad(cantidad)));

  void _marcar(List<Articulo> articulos, bool cogido) => guardar(
    context,
    _repo.marcarArticulos(_listaId, [for (final a in articulos) a.id], cogido),
  );

  void _borrar(List<Articulo> articulos) {
    final ids = [for (final a in articulos) a.id];
    setState(() => _ocultos.addAll(ids));
    guardar(context, _repo.borrarArticulos(_listaId, ids));
    final texto = articulos.length == 1
        ? '${articulos.single.nombre} borrado de la lista'
        : '${articulos.length} productos borrados de la lista';
    _avisos.currentState!
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          persist: false,
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () {
              if (!mounted) return;
              setState(() => _ocultos.removeAll(ids));
              guardar(context, _repo.crearArticulos(_listaId, articulos));
            },
          ),
        ),
      );
  }

  Future<void> _abrirEdicion(ListaCompra lista, Articulo articulo) async {
    final cambiado = await showModalBottomSheet<Articulo>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => EditarArticulo(articulo: articulo, grupos: lista.grupos),
    );
    if (cambiado != null && mounted) _editar(lista, cambiado);
  }

  Future<void> _hablar(
    ListaCompra lista,
    List<Articulo> actuales,
    Map<String, Producto> productos,
  ) async {
    FocusScope.of(context).unfocus();
    final dichos = await showModalBottomSheet<List<Articulo>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => VozHoja(
        dictado: widget.dictado,
        grupos: lista.grupos,
        productos: productos,
        // Lo que ya está en la lista manda, para sumar en vez de duplicar.
        enLista: [for (final a in actuales) a.nombre],
      ),
    );
    if (dichos == null || !mounted) return;
    for (final articulo in dichos) {
      _anadir(lista, actuales, articulo);
    }
  }

  void _abrirGrupos() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => GruposPantalla(repo: _repo, listaId: _listaId),
    ),
  );

  void _compartir() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => CompartirPantalla(
        repo: _repo,
        nombre: widget.nombre,
        listaId: _listaId,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _lista,
    builder: (context, estadoLista) {
      if (estadoLista.hasError) {
        return Scaffold(appBar: AppBar(), body: const Aviso.error());
      }
      if (!estadoLista.hasData) {
        return Scaffold(
          appBar: AppBar(),
          body: estadoLista.connectionState == ConnectionState.waiting
              ? const Cargando()
              : const Aviso.sinAcceso(),
        );
      }
      final lista = estadoLista.data!;
      return StreamBuilder(
        stream: _articulos,
        builder: (context, estado) {
          final articulos = estado.data
              ?.where((a) => !_ocultos.contains(a.id))
              .toList();
          return Scaffold(
            appBar: AppBar(
              title: Text(lista.nombre),
              actions: [
                IconButton(
                  onPressed: _compartir,
                  tooltip: 'Compartir',
                  icon: const Icon(Icons.group_outlined),
                ),
                IconButton(
                  onPressed: _abrirGrupos,
                  tooltip: 'Grupos',
                  icon: const Icon(Icons.category_outlined),
                ),
              ],
            ),
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ScaffoldMessenger(
                      key: _avisos,
                      child: Scaffold(
                        body: estado.hasError
                            ? const Aviso.error()
                            : articulos == null
                            ? const Cargando()
                            : _contenido(lista, articulos),
                      ),
                    ),
                  ),
                  if (Total.de(articulos ?? const []) case final total?)
                    _BarraTotal(total),
                  if (articulos != null && !estado.hasError)
                    StreamBuilder(
                      stream: _productos,
                      builder: (context, productos) => BarraAnadir(
                        grupos: lista.grupos,
                        productos: productos.data ?? const {},
                        alAnadir: (nuevo) => _anadir(lista, articulos, nuevo),
                        alHablar: () => _hablar(
                          lista,
                          articulos,
                          productos.data ?? const {},
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  Widget _contenido(ListaCompra lista, List<Articulo> articulos) {
    if (articulos.isEmpty) {
      return const Aviso(
        icono: Icons.playlist_add,
        titulo: 'La lista está vacía',
        texto:
            'Escribe abajo lo que quieres comprar o toca el micrófono y dilo.',
      );
    }
    final organizada = organizar(lista.grupos, articulos);
    final cogidos = organizada.cogidos;

    Widget fila(Articulo a) => FilaArticulo(
      key: ValueKey(a.id),
      articulo: a,
      alMarcar: () => _marcar([a], !a.cogido),
      alCambiarCantidad: (cantidad) => _cambiarCantidad(a, cantidad),
      alEditar: () => _abrirEdicion(lista, a),
      alBorrar: () => _borrar([a]),
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        for (final seccion in organizada.pendientes)
          _Tarjeta(
            key: ValueKey(seccion.grupo?.id ?? _sinGrupo),
            encogida: _encogidos.contains(seccion.grupo?.id ?? _sinGrupo),
            alEncoger: (si) => _encoger(seccion.grupo?.id ?? _sinGrupo, si),
            // Según su puesto en la lista de grupos, para que no cambie de
            // color cuando otro se queda vacío.
            colores: switch (seccion.grupo) {
              null => ColorTarjeta.neutro(context),
              final grupo => ColorTarjeta.de(
                context,
                lista.grupos.indexOf(grupo),
              ),
            },
            titulo: seccion.grupo != null || lista.grupos.isNotEmpty
                ? seccion.grupo?.nombre ?? 'Sin grupo'
                : null,
            filas: [for (final a in seccion.articulos) fila(a)],
          ),
        if (cogidos.isNotEmpty)
          _Tarjeta(
            key: const ValueKey(_cogido),
            encogida: _encogidos.contains(_cogido),
            alEncoger: (si) => _encoger(_cogido, si),
            colores: ColorTarjeta.neutro(context),
            titulo: 'Cogido',
            contar: true,
            menu: PopupMenuButton<void Function()>(
              tooltip: 'Opciones de lo cogido',
              onSelected: (accion) => accion(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => _marcar(cogidos, false),
                  child: const Text('Desmarcar todo'),
                ),
                PopupMenuItem(
                  value: () => _borrar(cogidos),
                  child: const Text('Borrar lo cogido'),
                ),
              ],
            ),
            filas: [for (final a in cogidos) fila(a)],
          ),
      ],
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({
    super.key,
    required this.colores,
    required this.titulo,
    required this.filas,
    required this.encogida,
    required this.alEncoger,
    this.contar = false,
    this.menu,
  });

  final ColorTarjeta colores;

  /// Sin título no se puede encoger.
  final String? titulo;
  final Widget? menu;
  final List<Widget> filas;
  final bool encogida;
  final ValueChanged<bool> alEncoger;

  /// Si enseña siempre cuántos hay, y no solo al encogerse.
  final bool contar;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
    color: colores.fondo,
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (titulo case final titulo?)
          Row(
            children: [
              Expanded(child: _cabecera(context, titulo)),
              ?menu,
            ],
          ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: Column(children: [if (titulo == null || !encogida) ...filas]),
        ),
      ],
    ),
  );

  Widget _cabecera(BuildContext context, String titulo) => Semantics(
    button: true,
    expanded: !encogida,
    child: InkWell(
      onTap: () => alEncoger(!encogida),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  contar || encogida ? '$titulo (${filas.length})' : titulo,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: colores.titulo,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              AnimatedRotation(
                turns: encogida ? 0 : 0.5,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.expand_more, color: colores.titulo),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _BarraTotal extends StatelessWidget {
  const _BarraTotal(this.total);

  final Total total;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final detalles = [
      if (total.cogido > 0) 'Cogido: ${formatearPrecio(total.cogido)}',
      if (total.sinPrecio > 0) '${total.sinPrecio} sin precio',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(detalles, style: tema.textTheme.bodySmall)),
          Text(
            'Total: ${formatearPrecio(total.total)}',
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
