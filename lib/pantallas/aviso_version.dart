import 'package:material_ui/material_ui.dart';

import '../version/actualizaciones.dart';
import '../version/version.dart';

/// Al abrir la app, avisa si hay una versión nueva que no se haya rechazado.
class AvisoVersion extends StatefulWidget {
  const AvisoVersion({
    super.key,
    required this.actualizaciones,
    required this.child,
  });

  final Actualizaciones actualizaciones;
  final Widget child;

  @override
  State<AvisoVersion> createState() => _AvisoVersionState();
}

class _AvisoVersionState extends State<AvisoVersion> {
  @override
  void initState() {
    super.initState();
    _comprobar();
  }

  Future<void> _comprobar() async {
    try {
      final pendientes = await widget.actualizaciones.pendientes();
      if (pendientes.isEmpty) return;
      final rechazada = await widget.actualizaciones.rechazada();
      final ultima = pendientes.first.version;
      if (rechazada != null && ultima.compareTo(rechazada) <= 0) return;
      if (mounted) {
        await _ensenar(context, widget.actualizaciones, pendientes);
      }
    } catch (error) {
      // Sin conexión no se molesta: se volverá a mirar la próxima vez.
      debugPrint('No se han podido buscar actualizaciones: $error');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Comprobación pedida desde el menú: siempre dice el resultado.
Future<void> buscarActualizaciones(
  BuildContext context,
  Actualizaciones actualizaciones,
) async {
  final mensajes = ScaffoldMessenger.of(context);
  void decir(String texto) =>
      mensajes.showSnackBar(SnackBar(content: Text(texto)));
  try {
    final instalada = await actualizaciones.instalada();
    final pendientes = await actualizaciones.pendientes();
    if (pendientes.isEmpty) {
      decir('Tienes la última versión ($instalada).');
    } else if (context.mounted) {
      await _ensenar(context, actualizaciones, pendientes);
    }
  } catch (error) {
    debugPrint('No se han podido buscar actualizaciones: $error');
    decir('No se ha podido comprobar. ¿Tienes internet?');
  }
}

Future<void> _ensenar(
  BuildContext context,
  Actualizaciones actualizaciones,
  List<Publicada> pendientes,
) async {
  final mensajes = ScaffoldMessenger.of(context);
  final actualizar = await showDialog<bool>(
    context: context,
    builder: (_) => _Novedades(pendientes),
  );
  if (actualizar ?? false) {
    if (!await actualizaciones.abrirDescarga()) {
      mensajes.showSnackBar(
        const SnackBar(content: Text('No se ha podido abrir GitHub.')),
      );
    }
  } else if (actualizar == false) {
    // Cerrar tocando fuera no cuenta como decir que no.
    await actualizaciones.rechazar(pendientes.first.version);
  }
}

class _Novedades extends StatelessWidget {
  const _Novedades(this.pendientes);

  final List<Publicada> pendientes;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return AlertDialog(
      title: Text('Nueva versión ${pendientes.first.version}'),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final p in pendientes) ...[
            // Con una sola versión, el número ya está en el título.
            if (pendientes.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(
                  'Versión ${p.version}',
                  style: tema.textTheme.titleSmall,
                ),
              ),
            for (final novedad in p.novedades)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(child: Text(novedad)),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          Text(
            'Se descarga desde GitHub y se instala encima, sin perder tus '
            'listas.',
            style: tema.textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Ahora no'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Actualizar'),
        ),
      ],
    );
  }
}
