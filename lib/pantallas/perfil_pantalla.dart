import 'package:material_ui/material_ui.dart';

import '../ajustes.dart';
import '../datos/nombre_propio.dart';
import '../datos/repositorio.dart';
import '../datos/sesion.dart';
import '../modelo/lista_compra.dart';
import '../version/actualizaciones.dart';
import 'aviso_version.dart';
import 'comun.dart';
import 'novedades_pantalla.dart';

/// Nombre para los demás, aspecto, versión de la app y cierre de sesión.
class PerfilPantalla extends StatefulWidget {
  const PerfilPantalla({
    super.key,
    required this.sesion,
    required this.usuario,
    required this.nombre,
    required this.repo,
    required this.ajustes,
    required this.actualizaciones,
  });

  final Sesion sesion;
  final Usuario usuario;
  final NombrePropio nombre;
  final Repositorio repo;
  final Ajustes ajustes;
  final Actualizaciones actualizaciones;

  @override
  State<PerfilPantalla> createState() => _PerfilPantallaState();
}

class _PerfilPantallaState extends State<PerfilPantalla> {
  late final _listas = widget.repo.listas();
  late final _version = widget.actualizaciones.instalada();

  /// Recién cambiado en esta pantalla.
  String? _nuevo;
  var _guardando = false;

  Future<void> _cambiarNombre(String? actual) async {
    final nombre = await pedirNombre(
      context,
      titulo: '¿Cómo te verán los demás?',
      ejemplo: 'Tu nombre',
      inicial: actual ?? '',
      maximo: ListaCompra.maximoNombreMiembro,
    );
    if (nombre == null || nombre == actual || !mounted) return;
    final mensajes = ScaffoldMessenger.of(context);
    setState(() => _guardando = true);
    try {
      await widget.nombre.cambiar(nombre);
      if (!mounted) return;
      _nuevo = nombre;
      guardar(context, widget.repo.cambiarNombre(nombre));
    } on FalloSesion catch (fallo) {
      mensajes.showSnackBar(
        SnackBar(
          content: Text(
            fallo == FalloSesion.sinConexion
                ? 'Hace falta internet para cambiar el nombre.'
                : 'No se ha podido cambiar el nombre.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _verNovedades() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) =>
          NovedadesPantalla(actualizaciones: widget.actualizaciones),
    ),
  );

  Future<void> _salir() async {
    final seguro = await confirmar(
      context,
      titulo: '¿Cerrar sesión?',
      texto:
          'Tus listas seguirán guardadas en tu cuenta. Si has hecho cambios '
          'sin conexión, conéctate antes para que se envíen.',
      accion: 'Cerrar sesión',
    );
    if (!seguro || !mounted) return;
    final mensajes = ScaffoldMessenger.of(context);
    try {
      await widget.sesion.salir();
    } on FalloSesion {
      mensajes.showSnackBar(
        const SnackBar(content: Text('No se ha podido cerrar la sesión.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Perfil')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        StreamBuilder(
          stream: _listas,
          builder: (context, estado) => _cabecera(
            _nuevo ??
                nombreEnListas(estado.data ?? const [], widget.usuario.id) ??
                widget.usuario.nombre,
          ),
        ),
        const _Apartado('Aspecto'),
        ValueListenableBuilder(
          valueListenable: widget.ajustes,
          builder: (context, modo, _) => SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Automático')),
              ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
            ],
            selected: {modo},
            onSelectionChanged: (elegido) =>
                widget.ajustes.cambiarModo(elegido.single),
          ),
        ),
        const _Apartado('Aplicación'),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              FutureBuilder(
                future: _version,
                builder: (context, estado) => ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Versión'),
                  trailing: Text('${estado.data ?? ''}'),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
                title: const Text('Novedades'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _verNovedades,
              ),
              ListTile(
                leading: const Icon(Icons.system_update_outlined),
                title: const Text('Buscar actualizaciones'),
                onTap: () =>
                    buscarActualizaciones(context, widget.actualizaciones),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: _salir,
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar sesión'),
        ),
      ],
    ),
  );

  Widget _cabecera(String? nombre) {
    final tema = Theme.of(context);
    return Column(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: tema.colorScheme.primary,
          foregroundColor: tema.colorScheme.onPrimary,
          child: nombre == null
              ? const Icon(Icons.person, size: 36)
              : Text(
                  nombre.characters.first.toUpperCase(),
                  style: const TextStyle(fontSize: 32),
                ),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(nombre ?? 'Pon tu nombre'),
            subtitle: const Text('Así te ven al compartir una lista'),
            trailing: IconButton(
              tooltip: 'Cambiar nombre',
              onPressed: _guardando ? null : () => _cambiarNombre(nombre),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
        ),
        if (widget.usuario.correo case final correo?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(correo, style: tema.textTheme.bodySmall),
          ),
      ],
    );
  }
}

class _Apartado extends StatelessWidget {
  const _Apartado(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
    child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
  );
}
