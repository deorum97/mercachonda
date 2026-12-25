/// Número de versión "1.2.3".
class Version implements Comparable<Version> {
  const Version(this.mayor, this.menor, this.parche);

  /// Admite "1.2.3" y "v1.2.3"; `null` para cualquier otra cosa.
  static Version? leer(String texto) {
    final m = RegExp(r'^v?(\d{1,6})\.(\d{1,6})\.(\d{1,6})$').firstMatch(texto);
    return m == null
        ? null
        : Version(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  }

  final int mayor;
  final int menor;
  final int parche;

  @override
  int compareTo(Version otra) {
    if (mayor != otra.mayor) return mayor.compareTo(otra.mayor);
    if (menor != otra.menor) return menor.compareTo(otra.menor);
    return parche.compareTo(otra.parche);
  }

  @override
  String toString() => '$mayor.$menor.$parche';
}

/// Una versión publicada y lo que trae.
class Publicada {
  const Publicada(this.version, this.novedades);

  final Version version;
  final List<String> novedades;
}
