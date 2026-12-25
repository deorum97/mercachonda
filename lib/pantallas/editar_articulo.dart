import 'package:material_ui/material_ui.dart';

import '../logica/cantidad.dart';
import '../logica/texto.dart';
import '../modelo/articulo.dart';
import '../modelo/lista_compra.dart';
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
  late var _unidad = widget.articulo.unidad;
  late var _grupoId = widget.articulo.grupoId;

  @override
  void dispose() {
    _nombre.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  bool get _valido =>
      limpiar(_nombre.text).isNotEmpty && leerCantidad(_cantidad.text) != null;

  void _guardar() => Navigator.pop(
    context,
    Articulo(
      id: widget.articulo.id,
      nombre: limpiar(_nombre.text),
      cantidad: leerCantidad(_cantidad.text)!,
      unidad: _unidad,
      grupoId: _grupoId,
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
