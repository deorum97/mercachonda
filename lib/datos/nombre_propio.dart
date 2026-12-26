import 'package:flutter/foundation.dart';

import '../ajustes.dart';
import '../modelo/lista_compra.dart';
import 'repositorio.dart';
import 'sesion.dart';

/// Cómo ven los demás al usuario. Es el mismo nombre en todas las listas y solo
/// se pregunta la primera vez que comparte o le invitan.
class NombrePropio {
  NombrePropio({
    required this.sesion,
    required this.usuario,
    required this.repo,
    required this.ajustes,
  });

  final Sesion sesion;
  final Usuario usuario;
  final Repositorio repo;
  final Ajustes ajustes;

  /// Elegido desde que se abrió la app; [usuario] puede no reflejarlo aún.
  String? _elegido;

  /// El nombre del perfil. Si no está `decidido`, es solo una propuesta (el de
  /// Google) y hay que preguntar.
  Future<({String? nombre, bool decidido})> leer() async {
    if (_elegido case final nombre?) return (nombre: nombre, decidido: true);
    final listas = await repo
        .listas()
        .first
        .timeout(const Duration(seconds: 2))
        .catchError((Object _) => const <ListaCompra>[]);
    if (nombreEnListas(listas, usuario.id) case final nombre?) {
      return (nombre: nombre, decidido: true);
    }
    return (
      nombre: usuario.nombre,
      decidido:
          usuario.nombre != null && await ajustes.nombreDecidido(usuario.id),
    );
  }

  /// Lo cambia en la cuenta. Lanza [FalloSesion].
  Future<void> cambiar(String nombre) async {
    await sesion.cambiarNombre(nombre);
    await _anotar(nombre);
  }

  /// Guarda en el perfil lo elegido al compartir. Si falla no se avisa: la
  /// lista ya lo tiene.
  Future<void> decidir(String nombre) async {
    await _anotar(nombre);
    if (nombre == usuario.nombre) return;
    try {
      await sesion.cambiarNombre(nombre);
    } on FalloSesion catch (fallo) {
      debugPrint('No se ha guardado el nombre en la cuenta: $fallo');
    }
  }

  Future<void> _anotar(String nombre) {
    _elegido = nombre;
    return ajustes.decidirNombre(usuario.id);
  }
}
