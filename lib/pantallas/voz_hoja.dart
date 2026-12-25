import 'package:material_ui/material_ui.dart';

import '../logica/cantidad.dart';
import '../logica/interpretar.dart';
import '../logica/organizar.dart';
import '../logica/texto.dart';
import '../modelo/articulo.dart';
import '../modelo/lista_compra.dart';
import '../modelo/producto.dart';
import '../modelo/unidad.dart';
import '../voz/dictado.dart';
import 'editar_articulo.dart';
import 'selector_cantidad.dart';

/// Escucha, enseña lo entendido para corregirlo y devuelve los artículos.
class VozHoja extends StatefulWidget {
  const VozHoja({
    super.key,
    required this.dictado,
    required this.grupos,
    required this.productos,
    required this.enLista,
  });

  final Dictado dictado;
  final List<Grupo> grupos;
  final Map<String, Producto> productos;
  final List<String> enLista;

  @override
  State<VozHoja> createState() => _VozHojaState();
}

class _VozHojaState extends State<VozHoja> {
  var _escuchando = false;
  var _parando = false;
  var _texto = '';
  FalloVoz? _fallo;
  final _articulos = <Articulo>[];

  @override
  void initState() {
    super.initState();
    _escuchar();
  }

  @override
  void dispose() {
    widget.dictado.cancelar();
    super.dispose();
  }

  void _escuchar() {
    setState(() {
      _escuchando = true;
      _parando = false;
      _texto = '';
      _fallo = null;
    });
    widget.dictado.empezar(
      alOir: (texto) {
        if (mounted) setState(() => _texto = texto);
      },
      alTerminar: (fallo) {
        if (!mounted) return;
        setState(() {
          _escuchando = false;
          _fallo = fallo;
          _apuntar(_texto);
          if (fallo == null && _articulos.isEmpty) _fallo = FalloVoz.nadaOido;
        });
      },
    );
  }

  void _parar() {
    setState(() => _parando = true);
    widget.dictado.parar();
  }

  void _apuntar(String frase) {
    final dictadas = interpretar(
      frase,
      conocidos: [
        ...widget.enLista,
        for (final p in widget.productos.values) p.nombre,
      ],
    );
    for (final d in dictadas) {
      final recordado = widget.productos[clave(d.nombre)];
      final unidad = d.unidad ?? recordado?.unidad ?? Unidad.unidad;
      final cantidad = d.cantidad ?? unidad.cantidadInicial;
      final repetido = buscarRepetido(_articulos, d.nombre, unidad);
      final articulo = Articulo(
        id: repetido?.id ?? nuevoId(),
        nombre: d.nombre,
        cantidad: repetido == null
            ? cantidad
            : sumar(repetido.cantidad, cantidad),
        unidad: unidad,
        grupoId:
            repetido?.grupoId ??
            grupoPorNombre(widget.grupos, recordado?.grupo)?.id,
      );
      if (repetido == null) {
        _articulos.add(articulo);
      } else {
        _articulos[_articulos.indexOf(repetido)] = articulo;
      }
    }
  }

  void _cambiar(Articulo antes, Articulo despues) {
    final i = _articulos.indexOf(antes);
    if (i >= 0) setState(() => _articulos[i] = despues);
  }

  Future<void> _editar(Articulo articulo) async {
    final cambiado = await showModalBottomSheet<Articulo>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => EditarArticulo(articulo: articulo, grupos: widget.grupos),
    );
    if (cambiado != null && mounted) _cambiar(articulo, cambiado);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _escuchando ? _alEscuchar(context) : _alRevisar(context),
      ),
    ),
  );

  List<Widget> _alEscuchar(BuildContext context) {
    final tema = Theme.of(context);
    return [
      Icon(Icons.mic, size: 56, color: tema.colorScheme.primary),
      const SizedBox(height: 8),
      Text(
        _parando ? 'Un momento...' : 'Te escucho',
        style: tema.textTheme.titleLarge,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 16),
      Flexible(
        child: SingleChildScrollView(
          reverse: true,
          child: Text(
            _texto.isEmpty
                ? 'Por ejemplo: "dos leches, un kilo de tomates y pan"'
                : _texto,
            style: _texto.isEmpty
                ? TextStyle(color: tema.colorScheme.onSurfaceVariant)
                : tema.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: _parando ? null : _parar,
        child: const Text('Listo'),
      ),
    ];
  }

  List<Widget> _alRevisar(BuildContext context) {
    final tema = Theme.of(context);
    return [
      if (_articulos.isNotEmpty) ...[
        Text('¿Es esto?', style: tema.textTheme.titleLarge),
        if (_texto.isNotEmpty)
          Text(
            '"$_texto"',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
          ),
        const SizedBox(height: 8),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [for (final a in _articulos) _fila(a)],
          ),
        ),
      ],
      if (_fallo case final fallo?)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(_explicar(fallo), textAlign: TextAlign.center),
        ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: _escuchar,
        icon: const Icon(Icons.mic),
        label: Text(_articulos.isEmpty ? 'Volver a hablar' : 'Decir más'),
      ),
      if (_articulos.isNotEmpty) ...[
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () => Navigator.pop(context, _articulos),
          child: Text(
            _articulos.length == 1
                ? 'Añadir 1 producto'
                : 'Añadir ${_articulos.length} productos',
          ),
        ),
      ],
    ];
  }

  Widget _fila(Articulo a) {
    final grupo = widget.grupos.where((g) => g.id == a.grupoId).firstOrNull;
    return ListTile(
      key: ValueKey(a.id),
      contentPadding: EdgeInsets.zero,
      horizontalTitleGap: 0,
      onTap: () => _editar(a),
      leading: IconButton(
        tooltip: 'Descartar ${a.nombre}',
        onPressed: () => setState(() => _articulos.remove(a)),
        icon: const Icon(Icons.close),
      ),
      title: Text(a.nombre),
      subtitle: grupo == null ? null : Text(grupo.nombre),
      trailing: SelectorCantidad(
        cantidad: a.cantidad,
        unidad: a.unidad,
        alTocar: () => _editar(a),
        alCambiar: (cantidad) => _cambiar(
          a,
          Articulo(
            id: a.id,
            nombre: a.nombre,
            cantidad: cantidad,
            unidad: a.unidad,
            grupoId: a.grupoId,
          ),
        ),
      ),
    );
  }

  static String _explicar(FalloVoz fallo) => switch (fallo) {
    FalloVoz.sinPermiso =>
      'Mercachonda no tiene permiso para usar el micrófono. Puedes darlo en '
          'Ajustes → Aplicaciones → Mercachonda → Permisos.',
    FalloVoz.noDisponible =>
      'Este móvil no tiene reconocimiento de voz en español. Suele venir con '
          'la app de Google.',
    FalloVoz.sinConexion =>
      'El reconocimiento de voz necesita internet en este móvil. Puedes '
          'escribir los productos mientras tanto.',
    FalloVoz.nadaOido => 'No he entendido ningún producto.',
    FalloVoz.otro => 'No se ha podido escuchar. Inténtalo otra vez.',
  };
}
