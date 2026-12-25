import 'package:material_ui/material_ui.dart';

import '../version/actualizaciones.dart';
import 'aviso_version.dart';
import 'comun.dart';

/// Qué trajo cada versión hasta la instalada.
class NovedadesPantalla extends StatefulWidget {
  const NovedadesPantalla({super.key, required this.actualizaciones});

  final Actualizaciones actualizaciones;

  @override
  State<NovedadesPantalla> createState() => _NovedadesPantallaState();
}

class _NovedadesPantallaState extends State<NovedadesPantalla> {
  late final _historial = widget.actualizaciones.historial();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Novedades')),
    body: FutureBuilder(
      future: _historial,
      builder: (context, estado) {
        if (estado.hasError) return const Aviso.error();
        final historial = estado.data;
        if (historial == null) return const Cargando();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [ListaNovedades(historial)],
        );
      },
    ),
  );
}
