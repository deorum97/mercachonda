import 'package:material_ui/material_ui.dart';

import 'ajustes.dart';
import 'app.dart';
import 'datos/conexion_firebase.dart';
import 'enlaces/enlaces.dart';
import 'version/actualizaciones_github.dart';
import 'voz/dictado_movil.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Antes de dibujar, para no enseñar un momento el modo que no es.
  final ajustes = await Ajustes.cargar();
  runApp(
    MercachondaApp(
      conectar: conectarFirebase,
      dictado: DictadoMovil(),
      actualizaciones: ActualizacionesGitHub(),
      ajustes: ajustes,
      invitaciones: codigosDeEnlaces(),
    ),
  );
}
