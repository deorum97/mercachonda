import 'package:material_ui/material_ui.dart';

import '../logica/cantidad.dart';
import '../logica/precio.dart';
import '../logica/texto.dart';
import '../modelo/articulo.dart';
import '../modelo/lista_compra.dart';
import '../modelo/unidad.dart';
import 'selector_cantidad.dart';

/// Hoja inferior de edición. Se cierra devolviendo el artículo cambiado.
class EditarArticulo extends StatefulWidget {
  const EditarArticulo({
    super.key,
    required this.articulo,
    required this.grupos,
  });

  final Articulo articulo;
  final List<Grupo> grupos;

  @override
  State<EditarArticulo> createState() => _EditarArticuloState();
}

class _EditarArticuloState extends State<EditarArticulo> {
  late final _nombre = TextEditingController(text: widget.articulo.nombre);
  late final _cantidad = TextEditingController(
    text: formatearCantidad(widget.articulo.cantidad),
  );
  late final _precio = TextEditingController(
    text: switch (widget.articulo.precio) {
      null => '',
      final precio => formatearCentimos(precio),
    },
  );
  late var _unidad = widget.articulo.unidad;
  late var _grupoId = widget.articulo.grupoId;

  @override
  void dispose() {
    _nombre.dispose();
    _cantidad.dispose();
    _precio.dispose();
    super.dispose();
  }

  /// El precio es opcional: vacío vale.
  bool get _precioValido =>
      _precio.text.trim().isEmpty || leerPrecio(_precio.text) != null;

  bool get _valido =>
      limpiar(_nombre.text).isNotEmpty &&
      leerCantidad(_cantidad.text) != null &&
      _precioValido;

  String? get _importe {
    final (precio, cantidad) = (
      leerPrecio(_precio.text),
      leerCantidad(_cantidad.text),
    );
    return precio == null || cantidad == null
        ? null
        : 'Total: ${formatearPrecio(importe(precio, cantidad, _unidad))}';
  }

  static String _nombreBase(Unidad unidad) => switch (unidad.base) {
    Unidad.kilo => 'kilo',
    Unidad.litro => 'litro',
    Unidad.paquete => 'paquete',
    _ => 'unidad',
  };

  void _guardar() => Navigator.pop(
    context,
    Articulo(
      id: widget.articulo.id,
      nombre: limpiar(_nombre.text),
      cantidad: leerCantidad(_cantidad.text)!,
      unidad: _unidad,
      grupoId: _grupoId,
      precio: leerPrecio(_precio.text),
    ),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nombre,
            maxLength: 100,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Producto',
              counterText: '',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cantidad,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Cantidad',
                    errorText: leerCantidad(_cantidad.text) == null
                        ? 'Escribe un número mayor que 0'
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 16),
              SelectorUnidad(
                unidad: _unidad,
                alCambiar: (u) => setState(() => _unidad = u),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('precio'),
            controller: _precio,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Precio por ${_nombreBase(_unidad)} (opcional)',
              suffixText: '€',
              helperText: _importe,
              errorText: _precioValido ? null : 'Escribe un precio como 1,20',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (widget.grupos.isNotEmpty) ...[
            const SizedBox(height: 16),
            SelectorGrupo(
              grupos: widget.grupos,
              grupoId: _grupoId,
              alCambiar: (id) => setState(() => _grupoId = id),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _valido ? _guardar : null,
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}
