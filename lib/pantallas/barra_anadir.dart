import 'package:material_ui/material_ui.dart';

import '../logica/organizar.dart';
import '../logica/precio.dart';
import '../logica/texto.dart';
import '../modelo/articulo.dart';
import '../modelo/lista_compra.dart';
import '../modelo/producto.dart';
import '../modelo/unidad.dart';
import 'selector_cantidad.dart';

/// Campo para apuntar productos. Al escribir muestra cantidad, unidad y grupo,
/// con lo que se usó la última vez para ese producto.
class BarraAnadir extends StatefulWidget {
  const BarraAnadir({
    super.key,
    required this.grupos,
    required this.productos,
    required this.alAnadir,
    required this.alHablar,
  });

  final List<Grupo> grupos;
  final Map<String, Producto> productos;
  final ValueChanged<Articulo> alAnadir;
  final VoidCallback alHablar;

  @override
  State<BarraAnadir> createState() => _BarraAnadirState();
}

class _BarraAnadirState extends State<BarraAnadir> {
  static const _maximoSugerencias = 6;

  final _texto = TextEditingController();
  final _foco = FocusNode();

  /// `null` mientras el usuario no elige: se usa lo recordado del producto.
  double? _cantidadElegida;
  Unidad? _unidadElegida;
  ({String? id})? _grupoElegido;

  @override
  void dispose() {
    _texto.dispose();
    _foco.dispose();
    super.dispose();
  }

  Producto? get _recordado => widget.productos[clave(_texto.text)];

  Unidad get _unidad => _unidadElegida ?? _recordado?.unidad ?? Unidad.unidad;

  double get _cantidad => _cantidadElegida ?? _unidad.cantidadInicial;

  String? get _grupoId {
    if (_grupoElegido case final elegido?) return elegido.id;
    return grupoPorNombre(widget.grupos, _recordado?.grupo)?.id;
  }

  List<Producto> get _sugerencias {
    final buscada = clave(_texto.text);
    if (buscada.isEmpty) return const [];
    return widget.productos.entries
        .where((e) => e.key != buscada && e.key.startsWith(buscada))
        .map((e) => e.value)
        .take(_maximoSugerencias)
        .toList();
  }

  void _elegir(Producto producto) => setState(() {
    _texto.value = TextEditingValue(
      text: producto.nombre,
      selection: TextSelection.collapsed(offset: producto.nombre.length),
    );
  });

  void _anadir() {
    final nombre = limpiar(_texto.text);
    if (nombre.isEmpty) return;
    widget.alAnadir(
      Articulo(
        id: nuevoId(),
        nombre: nombre,
        cantidad: _cantidad,
        unidad: _unidad,
        grupoId: _grupoId,
        precio: precioRecordado(_recordado, _unidad),
      ),
    );
    setState(() {
      _texto.clear();
      _cantidadElegida = null;
      _unidadElegida = null;
      _grupoElegido = null;
    });
    // El teclado sigue abierto para apuntar varios seguidos.
    _foco.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final escribiendo = limpiar(_texto.text).isNotEmpty;
    final sugerencias = _sugerencias;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (sugerencias.isNotEmpty)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final p in sugerencias)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(p.nombre),
                          onPressed: () => _elegir(p),
                        ),
                      ),
                  ],
                ),
              ),
            if (escribiendo)
              Row(
                children: [
                  SelectorCantidad(
                    cantidad: _cantidad,
                    unidad: _unidad,
                    alCambiar: (c) => setState(() => _cantidadElegida = c),
                  ),
                  SelectorUnidad(
                    unidad: _unidad,
                    alCambiar: (u) => setState(() {
                      _unidadElegida = u;
                      _cantidadElegida = null;
                    }),
                  ),
                  if (widget.grupos.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: SelectorGrupo(
                        grupos: widget.grupos,
                        grupoId: _grupoId,
                        alCambiar: (id) =>
                            setState(() => _grupoElegido = (id: id)),
                      ),
                    ),
                  ],
                ],
              ),
            Row(
              // Sin clave, al aparecer las filas de arriba Flutter recrearía el
              // campo y se perdería lo que se está escribiendo.
              key: const ValueKey('campo'),
              children: [
                Expanded(
                  child: TextField(
                    controller: _texto,
                    focusNode: _foco,
                    maxLength: 100,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: 'Añadir producto',
                      counterText: '',
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    onEditingComplete: _anadir,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: escribiendo
                      ? 'Añadir a la lista'
                      : 'Añadir hablando',
                  onPressed: escribiendo ? _anadir : widget.alHablar,
                  icon: Icon(escribiendo ? Icons.arrow_upward : Icons.mic),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
