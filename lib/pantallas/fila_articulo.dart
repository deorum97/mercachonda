import 'package:material_ui/material_ui.dart';

import '../logica/cantidad.dart';
import '../logica/precio.dart';
import '../modelo/articulo.dart';
import 'selector_cantidad.dart';

/// Tocar marca o desmarca, mantener pulsado edita y deslizar borra.
class FilaArticulo extends StatelessWidget {
  const FilaArticulo({
    super.key,
    required this.articulo,
    required this.alMarcar,
    required this.alCambiarCantidad,
    required this.alEditar,
    required this.alBorrar,
  });

  final Articulo articulo;
  final VoidCallback alMarcar;
  final ValueChanged<double> alCambiarCantidad;
  final VoidCallback alEditar;
  final VoidCallback alBorrar;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final a = articulo;
    return Dismissible(
      key: ValueKey(a.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => alBorrar(),
      background: Container(
        color: colores.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete_outline, color: colores.onErrorContainer),
      ),
      child: ListTile(
        onTap: alMarcar,
        onLongPress: alEditar,
        contentPadding: const EdgeInsets.only(left: 4, right: 4),
        horizontalTitleGap: 4,
        leading: Checkbox(value: a.cogido, onChanged: (_) => alMarcar()),
        title: Text(
          a.nombre,
          style: a.cogido
              ? TextStyle(
                  decoration: TextDecoration.lineThrough,
                  color: colores.onSurfaceVariant,
                )
              : null,
        ),
        subtitle: switch (importeDe(a)) {
          null => null,
          final cuesta when cuesta == a.precio => Text(formatearPrecio(cuesta)),
          final cuesta => Text(
            '${formatearPrecio(cuesta)} · '
            '${formatearPrecio(a.precio!)}/${a.unidad.base.etiqueta}',
          ),
        },
        trailing: a.cogido
            ? Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(
                  '${formatearCantidad(a.cantidad)} ${a.unidad.etiqueta}',
                ),
              )
            : SelectorCantidad(
                cantidad: a.cantidad,
                unidad: a.unidad,
                alCambiar: alCambiarCantidad,
                alTocar: alEditar,
              ),
      ),
    );
  }
}
