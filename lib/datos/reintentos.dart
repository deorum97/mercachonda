import 'dart:async';

/// Vuelve a suscribirse a [abrir] cuando falla con un error [recuperable].
///
/// Hace falta porque una escucha de Firestore que recibe un error queda cerrada
/// para siempre, y los artículos de una lista recién creada pueden pedirse
/// antes de que el servidor sepa que la lista existe.
Stream<T> conReintentos<T>(
  Stream<T> Function() abrir, {
  required bool Function(Object error) recuperable,
  int intentos = 5,
  Duration espera = const Duration(milliseconds: 500),
}) {
  late final StreamController<T> salida;
  StreamSubscription<T>? escucha;
  Timer? pausa;
  var fallos = 0;

  void suscribir() {
    escucha = abrir().listen(
      salida.add,
      onError: (Object error, StackTrace traza) {
        if (recuperable(error) && fallos < intentos) {
          escucha?.cancel();
          pausa = Timer(espera * (1 << fallos), suscribir);
          fallos++;
        } else {
          salida.addError(error, traza);
        }
      },
    );
  }

  salida = StreamController<T>(
    onListen: suscribir,
    onCancel: () {
      pausa?.cancel();
      return escucha?.cancel();
    },
  );
  return salida.stream;
}
