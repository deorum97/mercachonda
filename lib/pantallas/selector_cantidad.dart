import 'package:material_ui/material_ui.dart';

import '../logica/cantidad.dart';
import '../modelo/lista_compra.dart';
import '../modelo/unidad.dart';

/// − 2 ud. +
class SelectorCantidad extends StatelessWidget {
  const SelectorCantidad({
    super.key,
    required this.cantidad,
    required this.unidad,
    required this.alCambiar,
    this.alTocar,
  });

  final double cantidad;
  final Unidad unidad;
  final ValueChanged<double> alCambiar;

  /// Al tocar la cantidad.
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final menos = restarPaso(cantidad, unidad);
    final mas = sumar(cantidad, unidad.paso);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Quitar',
          onPressed: menos == cantidad ? null : () => alCambiar(menos),
          icon: const Icon(Icons.remove),
        ),
        InkWell(
          onTap: alTocar,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44),
              child: Text(
                '${formatearCantidad(cantidad)} ${unidad.etiqueta}',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Añadir uno más',
          onPressed: mas == cantidad ? null : () => alCambiar(mas),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}

class SelectorUnidad extends StatelessWidget {
  const SelectorUnidad({
    super.key,
    required this.unidad,
    required this.alCambiar,
  });

  final Unidad unidad;
  final ValueChanged<Unidad> alCambiar;

  @override
  Widget build(BuildContext context) => DropdownButton<Unidad>(
    value: unidad,
    underline: const SizedBox.shrink(),
    items: [
      for (final u in Unidad.values)
        DropdownMenuItem(value: u, child: Text(u.etiqueta)),
    ],
    onChanged: (u) => alCambiar(u!),
  );
}

class SelectorGrupo extends StatelessWidget {
  const SelectorGrupo({
    super.key,
    required this.grupos,
    required this.grupoId,
    required this.alCambiar,
  });

  final List<Grupo> grupos;
  final String? grupoId;
  final ValueChanged<String?> alCambiar;

  @override
  Widget build(BuildContext context) => DropdownButton<String?>(
    // El grupo elegido puede haberse borrado desde otro móvil.
    value: grupos.any((g) => g.id == grupoId) ? grupoId : null,
    isExpanded: true,
    underline: const SizedBox.shrink(),
    items: [
      const DropdownMenuItem(child: Text('Sin grupo')),
      for (final g in grupos)
        DropdownMenuItem(
          value: g.id,
          child: Text(g.nombre, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: alCambiar,
  );
}
