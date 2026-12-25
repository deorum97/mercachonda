import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../version/actualizaciones.dart';
import '../version/version.dart';
import 'aviso_version.dart';

enum _Paso { ofrecer, descargar, instalar, fallo }

/// Enseña las novedades, descarga la versión nueva y abre el instalador.
///
/// Se cierra con `false` solo si se dice que ahora no.
class DialogoActualizar extends StatefulWidget {
  const DialogoActualizar({
    super.key,
    required this.actualizaciones,
    required this.pendientes,
  });

  final Actualizaciones actualizaciones;
  final List<Publicada> pendientes;

  @override
  State<DialogoActualizar> createState() => _DialogoActualizarState();
}

class _DialogoActualizarState extends State<DialogoActualizar> {
  var _paso = _Paso.ofrecer;
  Descarga? _descarga;
  StreamSubscription<Descarga>? _escucha;

  Version get _version => widget.pendientes.first.version;

  @override
  void dispose() {
    _escucha?.cancel();
    super.dispose();
  }

  void _descargar() {
    setState(() {
      _paso = _Paso.descargar;
      _descarga = null;
    });
    _escucha = widget.actualizaciones
        .descargar(_version)
        .listen(
          (descarga) => setState(() => _descarga = descarga),
          onError: _alFallar,
          onDone: _instalar,
          cancelOnError: true,
        );
  }

  Future<void> _instalar() async {
    setState(() => _paso = _Paso.instalar);
    try {
      await widget.actualizaciones.instalar(_version);
    } catch (error) {
      _alFallar(error);
    }
  }

  void _alFallar(Object error) {
    debugPrint('No se ha podido actualizar: $error');
    if (mounted) setState(() => _paso = _Paso.fallo);
  }

  Future<void> _abrirGitHub() async {
    final mensajes = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    if (!await widget.actualizaciones.abrirDescarga()) {
      mensajes.showSnackBar(
        const SnackBar(content: Text('No se ha podido abrir GitHub.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    // Un toque fuera no debe cortar la descarga; para eso está "Cancelar".
    canPop: _paso != _Paso.descargar,
    child: AlertDialog(
      title: Text('Nueva versión $_version'),
      scrollable: true,
      content: switch (_paso) {
        _Paso.ofrecer => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListaNovedades(widget.pendientes),
            const SizedBox(height: 8),
            Text(
              'Se instala encima, sin perder tus listas.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        _Paso.descargar => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: _descarga?.fraccion),
            const SizedBox(height: 12),
            Text(switch (_descarga) {
              null => 'Descargando...',
              final d =>
                'Descargando: ${_megas(d.recibido)} de ${_megas(d.total)} MB',
            }),
          ],
        ),
        _Paso.instalar => const Text(
          'Confirma la instalación en la ventana de Android. La primera vez '
          'te pedirá permitir que Mercachonda instale aplicaciones; después, '
          'vuelve aquí y toca Instalar.',
        ),
        _Paso.fallo => const Text(
          'No se ha podido actualizar. Comprueba la conexión y el espacio '
          'libre, o descárgala desde GitHub.',
        ),
      },
      actions: switch (_paso) {
        _Paso.ofrecer => [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ahora no'),
          ),
          FilledButton(onPressed: _descargar, child: const Text('Actualizar')),
        ],
        _Paso.descargar => [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
        ],
        _Paso.instalar => [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          FilledButton(onPressed: _instalar, child: const Text('Instalar')),
        ],
        _Paso.fallo => [
          TextButton(
            onPressed: _abrirGitHub,
            child: const Text('Abrir GitHub'),
          ),
          FilledButton(onPressed: _descargar, child: const Text('Reintentar')),
        ],
      },
    ),
  );

  static String _megas(int bytes) =>
      (bytes / 1000000).toStringAsFixed(1).replaceAll('.', ',');
}
