enum FalloVoz {
  /// No se dio permiso para usar el micrófono.
  sinPermiso,

  /// El móvil no tiene reconocimiento de voz, o no en español.
  noDisponible,

  /// El reconocimiento necesita internet y no hay.
  sinConexion,
  nadaOido,
  otro,
}

/// Pasa la voz a texto. Aísla las pantallas del reconocedor que se use.
abstract interface class Dictado {
  /// Empieza a escuchar.
  ///
  /// [alOir] recibe cada vez el texto completo entendido hasta el momento.
  /// [alTerminar] se llama una sola vez, por silencio, por [parar] o por un
  /// fallo; después ya no llega más texto.
  Future<void> empezar({
    required void Function(String texto) alOir,
    required void Function(FalloVoz? fallo) alTerminar,
  });

  /// Deja de escuchar y espera al último texto.
  Future<void> parar();

  /// Deja de escuchar y descarta lo que falte. No llama a `alTerminar`.
  Future<void> cancelar();
}
