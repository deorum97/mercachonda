import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'datos/conexion_firebase.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MercachondaApp(conectar: conectarFirebase));
}
