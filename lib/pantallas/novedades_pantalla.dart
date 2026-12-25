import 'package:material_ui/material_ui.dart';

import '../version/actualizaciones.dart';
import '../version/version.dart';
import 'aviso_version.dart';
import 'comun.dart';

/// Versión instalada y qué trajo cada una.
class NovedadesPantalla extends StatefulWidget {
  const NovedadesPantalla({super.key, required this.actualizaciones});

  final Actualizaciones actualizaciones;

  @override
  State<NovedadesPantalla> createState() => _NovedadesPantallaState();
}

class _NovedadesPantallaState extends State<NovedadesPantalla> {
  late final Future<(Version, List<Publicada>)> _datos = (
    widget.actualizaciones.instalada(),
    widget.actualizaciones.historial(),
  ).wait;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Novedades')),
    body: FutureBuilder(
      future: _datos,
      builder: (context, estado) {
        if (estado.hasError) return const Aviso.error();
        final datos = estado.data;
        if (datos == null) return const Cargando();
        final (instalada, historial) = datos;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Tienes la versión $instalada'),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () =>
                    buscarActualizaciones(context, widget.actualizaciones),
                child: const Text('Buscar actualizaciones'),
              ),
            ),
            const SizedBox(height: 8),
            ListaNovedades(historial),
          ],
        );
      },
    ),
  );
}
