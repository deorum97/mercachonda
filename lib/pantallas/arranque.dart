import 'package:material_ui/material_ui.dart';

import '../datos/conexion_firebase.dart';
import '../datos/repositorio.dart';
import '../voz/dictado.dart';
import 'comun.dart';
import 'listas_pantalla.dart';

/// Conecta con los datos y, si no puede, explica por qué y deja reintentar.
class Arranque extends StatefulWidget {
  const Arranque({super.key, required this.conectar, required this.dictado});

  final Future<Repositorio> Function() conectar;
  final Dictado dictado;

  @override
  State<Arranque> createState() => _ArranqueState();
}

class _ArranqueState extends State<Arranque> {
  late Future<Repositorio> _conexion = _conectar();

  Future<Repositorio> _conectar() async {
    try {
      return await widget.conectar();
    } catch (error) {
      debugPrint('No se ha podido conectar: $error');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _conexion,
    builder: (context, estado) {
      if (estado.connectionState != ConnectionState.done) {
        return const Scaffold(body: Cargando());
      }
      if (estado.data case final repo?) {
        return ListasPantalla(repo: repo, dictado: widget.dictado);
      }
      if (estado.error is FirebaseSinConfigurar) {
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
      return Scaffold(
        body: Aviso(
          icono: Icons.cloud_off_outlined,
          titulo: 'No se ha podido conectar',
          texto:
              'La primera vez hace falta internet. Después podrás usar tus '
              'listas también sin cobertura.',
          accion: FilledButton(
            onPressed: () => setState(() {
              _conexion = _conectar();
            }),
            child: const Text('Reintentar'),
          ),
        ),
      );
    },
  );
}
