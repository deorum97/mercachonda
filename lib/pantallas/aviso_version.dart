import 'package:material_ui/material_ui.dart';

import '../version/actualizaciones.dart';
import '../version/version.dart';
import 'dialogo_actualizar.dart';

/// Al abrir la app o volver a ella, avisa si hay una versión nueva que no se
/// haya rechazado. Si se acaba de actualizar, cuenta qué ha cambiado.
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
  static const _descanso = Duration(minutes: 10);

  late final AppLifecycleListener _ciclo;
  var _ocupado = false;
  DateTime? _ultima;

  Actualizaciones get _actualizaciones => widget.actualizaciones;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(onResume: _comprobar);
    _comprobar();
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  Future<void> _comprobar() async {
    final ultima = _ultima;
    if (_ocupado ||
        (ultima != null && DateTime.now().difference(ultima) < _descanso)) {
      return;
    }
    _ocupado = true;
    try {
      if (!await _avisarDeNueva()) await _contarCambios();
    } catch (error) {
      debugPrint('No se han podido enseñar las novedades: $error');
    } finally {
      _ocupado = false;
    }
  }

  /// Devuelve si ha enseñado el aviso.
  Future<bool> _avisarDeNueva() async {
    final List<Publicada> pendientes;
    try {
      pendientes = await _actualizaciones.pendientes();
    } catch (error) {
      // Sin conexión no se molesta: se mirará otra vez al volver a la app.
      debugPrint('No se han podido buscar actualizaciones: $error');
      return false;
    }
    _ultima = DateTime.now();
    if (pendientes.isEmpty) return false;
    final rechazada = await _actualizaciones.rechazada();
    if (rechazada != null &&
        pendientes.first.version.compareTo(rechazada) <= 0) {
      return false;
    }
    if (!mounted) return false;
    await _ensenar(context, _actualizaciones, pendientes);
    return true;
  }

  Future<void> _contarCambios() async {
    final instalada = await _actualizaciones.instalada();
    final vista = await _actualizaciones.vista();
    if (vista != null && instalada.compareTo(vista) <= 0) return;
    final cambios = [
      for (final p in await _actualizaciones.historial())
        // La primera vez solo se cuenta la versión instalada.
        if (vista == null
            ? p.version.compareTo(instalada) == 0
            : p.version.compareTo(vista) > 0)
          p,
    ];
    await _actualizaciones.marcarVista(instalada);
    if (cambios.isEmpty || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Novedades de la versión $instalada'),
        scrollable: true,
        content: ListaNovedades(cambios),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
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
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (_) => DialogoActualizar(
      actualizaciones: actualizaciones,
      pendientes: pendientes,
    ),
  );
  // Cerrar de otra forma no cuenta como decir que no.
  if (respuesta == false) {
    await actualizaciones.rechazar(pendientes.first.version);
  }
}

/// Novedades de cada versión. Con una sola no se repite el número, que ya sale
/// en el título.
class ListaNovedades extends StatelessWidget {
  const ListaNovedades(this.versiones, {super.key});

  final List<Publicada> versiones;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final p in versiones) ...[
        if (versiones.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text(
              'Versión ${p.version}',
              style: Theme.of(context).textTheme.titleSmall,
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
    ],
  );
}
