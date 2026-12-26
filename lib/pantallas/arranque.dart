import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ajustes.dart';
import '../datos/conexion_firebase.dart';
import '../datos/sesion.dart';
import '../version/actualizaciones.dart';
import '../voz/dictado.dart';
import 'comun.dart';
import 'entrar_pantalla.dart';
import 'listas_pantalla.dart';

/// Arranca los datos y enseña el acceso o las listas, según haya sesión.
class Arranque extends StatefulWidget {
  const Arranque({
    super.key,
    required this.conectar,
    required this.dictado,
    required this.actualizaciones,
    required this.ajustes,
    required this.invitaciones,
  });

  final Future<Sesion> Function() conectar;
  final Dictado dictado;
  final Actualizaciones actualizaciones;
  final Ajustes ajustes;
  final Stream<String> invitaciones;

  @override
  State<Arranque> createState() => _ArranqueState();
}

class _ArranqueState extends State<Arranque> {
  Sesion? _sesion;
  Object? _error;

  /// Se sabe si hay alguien dentro.
  var _comprobado = false;
  Usuario? _usuario;
  StreamSubscription<Usuario?>? _escucha;

  /// Código de un enlace que aún no se ha atendido: espera a que haya sesión.
  final _invitacion = ValueNotifier<String?>(null);
  late final StreamSubscription<String> _escuchaInvitaciones;

  @override
  void initState() {
    super.initState();
    _escuchaInvitaciones = widget.invitaciones.listen(
      (codigo) => _invitacion.value = codigo,
      onError: (Object error) => debugPrint('Fallo de los enlaces: $error'),
    );
    _conectar();
  }

  @override
  void dispose() {
    _escucha?.cancel();
    _escuchaInvitaciones.cancel();
    _invitacion.dispose();
    super.dispose();
  }

  Future<void> _conectar() async {
    try {
      final sesion = await widget.conectar();
      if (!mounted) return;
      _sesion = sesion;
      _escucha = sesion.usuario.listen(_alCambiar);
    } catch (error) {
      debugPrint('No se ha podido arrancar: $error');
      if (mounted) setState(() => _error = error);
    }
  }

  void _alCambiar(Usuario? usuario) {
    // Si la sesión termina con una lista abierta, se cierra.
    if (_usuario != null && usuario?.id != _usuario?.id) {
      Navigator.of(context).popUntil((ruta) => ruta.isFirst);
    }
    setState(() {
      _comprobado = true;
      _usuario = usuario;
    });
  }

  void _reintentar() {
    setState(() => _error = null);
    _conectar();
  }

  @override
  Widget build(BuildContext context) {
    if (_error is FirebaseSinConfigurar) {
      return const Scaffold(
        body: Aviso(
          icono: Icons.settings_outlined,
          titulo: 'Falta configurar Firebase',
          texto:
              'Esta versión se ha creado sin el archivo '
              'google-services.json. Los pasos están en el README.',
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        body: Aviso(
          icono: Icons.cloud_off_outlined,
          titulo: 'No se ha podido arrancar',
          texto: 'Inténtalo de nuevo. Si sigue igual, reinicia la app.',
          accion: FilledButton(
            onPressed: _reintentar,
            child: const Text('Reintentar'),
          ),
        ),
      );
    }
    final sesion = _sesion;
    if (sesion == null || !_comprobado) return const Scaffold(body: Cargando());
    return switch (_usuario) {
      null => EntrarPantalla(sesion: sesion, invitacion: _invitacion),
      final usuario => ListasPantalla(
        key: ValueKey(usuario.id),
        sesion: sesion,
        usuario: usuario,
        dictado: widget.dictado,
        actualizaciones: widget.actualizaciones,
        ajustes: widget.ajustes,
        invitacion: _invitacion,
      ),
    };
  }
}
