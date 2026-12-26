import 'package:app_links/app_links.dart';

import '../modelo/invitacion.dart';

/// Códigos de los enlaces de invitación con los que se abre la app, incluido
/// el que la haya arrancado.
Stream<String> codigosDeEnlaces() => AppLinks().uriLinkStream
    .map(Invitacion.leerEnlace)
    .where((codigo) => codigo != null)
    .cast<String>();
