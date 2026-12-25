import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'datos/conexion_firebase.dart';
import 'version/actualizaciones_github.dart';
import 'voz/dictado_movil.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MercachondaApp(
      conectar: conectarFirebase,
      dictado: DictadoMovil(),
      actualizaciones: ActualizacionesGitHub(),
    ),
  );
}
