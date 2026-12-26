import 'dart:math';

/// Permite entrar en una lista a quien conozca el código, hasta que caduca.
class Invitacion {
  const Invitacion({required this.codigo, required this.caduca});

  /// Con un código nuevo, imposible de adivinar.
  factory Invitacion.nueva() {
    final azar = Random.secure();
    return Invitacion(
      codigo: [
        for (var i = 0; i < _largo; i++) _letras[azar.nextInt(_letras.length)],
      ].join(),
      caduca: DateTime.now().add(duracion),
    );
  }

  static const duracion = Duration(days: 7);
  static const _largo = 8;

  /// Sin 0, O, 1, I ni L, que se confunden. Debe coincidir con las reglas.
  static const _letras = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  final String codigo;
  final DateTime caduca;

  bool get vigente => caduca.isAfter(DateTime.now());

  /// "ABCD-2345"
  String get legible => '${codigo.substring(0, 4)}-${codigo.substring(4)}';

  static const _web = 'https://deorum97.github.io/mercachonda/unirse/';

  /// Abre la app o, si no está instalada, una página para descargarla
  /// (`docs/unirse`). El código va tras "#" para que no llegue al servidor.
  String get enlace => '$_web#$codigo';

  /// Código de un [enlace], o del que usa esa página para abrir la app:
  /// `mercachonda://unirse/ABCD2345`.
  static String? leerEnlace(Uri enlace) => switch (enlace) {
    Uri(scheme: 'mercachonda', host: 'unirse', pathSegments: [final codigo]) =>
      leerCodigo(codigo),
    _ when '$enlace'.startsWith(_web) => leerCodigo(enlace.fragment),
    _ => null,
  };

  /// Código tal como lo escribe una persona, con guiones, espacios o
  /// minúsculas. `null` si no puede ser un código.
  static String? leerCodigo(String texto) {
    final codigo = texto.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    return codigo.length == _largo && codigo.split('').every(_letras.contains)
        ? codigo
        : null;
  }
}
