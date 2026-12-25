import '../modelo/unidad.dart';
import 'cantidad.dart';
import 'productos_comunes.dart';
import 'texto.dart';

/// Producto entendido en una frase.
class Dictada {
  const Dictada(this.nombre, {this.cantidad, this.unidad});

  final String nombre;

  /// `null` si no se dijo ninguna cantidad.
  final double? cantidad;

  /// `null` si no se dijo ninguna cantidad ni unidad.
  final Unidad? unidad;

  @override
  String toString() => '$nombre|$cantidad|${unidad?.codigo}';
}

/// Convierte "dos leches, un kilo de tomates y pan" en productos.
///
/// Los reconocedores no suelen poner comas, así que también separa cuando
/// empieza una cantidad nueva y cuando reconoce varios productos seguidos.
/// [conocidos] son nombres que ya usa la persona, por orden de preferencia.
List<Dictada> interpretar(
  String frase, {
  Iterable<String> conocidos = const [],
}) => _Interprete(_palabras(frase), _Vocabulario(conocidos)).leer();

const _numeros = <String, double>{
  'un': 1, 'uno': 1, 'una': 1, 'dos': 2, 'tres': 3, 'cuatro': 4, //
  'cinco': 5, 'seis': 6, 'siete': 7, 'ocho': 8, 'nueve': 9, 'diez': 10,
  'once': 11, 'doce': 12, 'trece': 13, 'catorce': 14, 'quince': 15,
  'dieciseis': 16, 'diecisiete': 17, 'dieciocho': 18, 'diecinueve': 19,
  'veinte': 20, 'veintiun': 21, 'veintiuno': 21, 'veintiuna': 21,
  'veintidos': 22, 'veintitres': 23, 'veinticuatro': 24, 'veinticinco': 25,
  'veintiseis': 26, 'veintisiete': 27, 'veintiocho': 28, 'veintinueve': 29,
  'treinta': 30, 'cuarenta': 40, 'cincuenta': 50, 'sesenta': 60,
  'setenta': 70, 'ochenta': 80, 'noventa': 90, 'cien': 100, 'ciento': 100,
  'doscientos': 200, 'doscientas': 200, 'trescientos': 300,
  'trescientas': 300, 'cuatrocientos': 400, 'cuatrocientas': 400,
  'quinientos': 500, 'quinientas': 500, 'seiscientos': 600,
  'seiscientas': 600, 'setecientos': 700, 'setecientas': 700,
  'ochocientos': 800, 'ochocientas': 800, 'novecientos': 900,
  'novecientas': 900, 'mil': 1000,
};

const _unidades = <String, (Unidad, double)>{
  'kilo': (Unidad.kilo, 1), 'kilos': (Unidad.kilo, 1), //
  'kg': (Unidad.kilo, 1), 'kgs': (Unidad.kilo, 1),
  'kilogramo': (Unidad.kilo, 1), 'kilogramos': (Unidad.kilo, 1),
  'gramo': (Unidad.gramo, 1), 'gramos': (Unidad.gramo, 1),
  'g': (Unidad.gramo, 1), 'gr': (Unidad.gramo, 1), 'grs': (Unidad.gramo, 1),
  'litro': (Unidad.litro, 1), 'litros': (Unidad.litro, 1),
  'l': (Unidad.litro, 1),
  'mililitro': (Unidad.mililitro, 1), 'mililitros': (Unidad.mililitro, 1),
  'ml': (Unidad.mililitro, 1),
  'centilitro': (Unidad.mililitro, 10), 'centilitros': (Unidad.mililitro, 10),
  'cl': (Unidad.mililitro, 10),
  'paquete': (Unidad.paquete, 1), 'paquetes': (Unidad.paquete, 1),
  'unidad': (Unidad.unidad, 1), 'unidades': (Unidad.unidad, 1),
  'ud': (Unidad.unidad, 1), 'uds': (Unidad.unidad, 1),
  'docena': (Unidad.unidad, 12), 'docenas': (Unidad.unidad, 12),
  'par': (Unidad.unidad, 2),
};

/// Tras estas palabras un número es parte del nombre: "pan de siete cereales".
const _enlaces = {'de', 'del', 'con', 'sin', 'al', 'a', 'para', 'por'};

/// Lo que se dice alrededor de los productos, pero no es un producto.
const _relleno = {
  'quiero', 'quería', 'queria', 'necesito', 'necesitamos', 'añade', 'añadir', //
  'añademe', 'apunta', 'apuntame', 'pon', 'ponme', 'poner', 'compra',
  'comprar', 'comprame', 'hay', 'que', 'me', 'tambien', 'ademas', 'luego',
  'despues', 'eh', 'em', 'pues', 'vale', 'el', 'la', 'los', 'las', 'unos',
  'unas', 'algo', 'de', 'mas', 'otro', 'otra', 'y', 'e',
};

/// Una palabra tal como se dijo y su forma para comparar. Los separadores
/// (comas, puntos) son palabras con [clave] vacía.
typedef _Palabra = ({String texto, String clave});

List<_Palabra> _palabras(String frase) => [
  for (final m in RegExp(
    r'\d+/\d+|\d+(?:[.,]\d+)?|[½¼¾]|[\p{L}\p{N}][\p{L}\p{M}\p{N}\-’&]*|[,;.\n]',
    unicode: true,
  ).allMatches(frase))
    (texto: m[0]!, clave: _claveDe(m[0]!)),
];

String _claveDe(String t) => RegExp(r'^[\d½¼¾]').hasMatch(t) ? t : clave(t);

double? _cifra(String t) {
  const fracciones = {'½': 0.5, '¼': 0.25, '¾': 0.75};
  if (fracciones[t] case final f?) return f;
  if (t.split('/') case [final a, final b]) {
    final (x, y) = (double.tryParse(a), double.tryParse(b));
    return x == null || y == null || y == 0 ? null : x / y;
  }
  return leerCantidad(t);
}

typedef _Medida = ({double cantidad, Unidad unidad, bool explicita, int fin});

class _Interprete {
  _Interprete(this._p, this._vocabulario);

  final List<_Palabra> _p;
  final _Vocabulario _vocabulario;
  final _resultado = <Dictada>[];

  final _nombre = <String>[];
  _Medida? _medida;

  String _clave(int i) => i < _p.length ? _p[i].clave : '';

  List<Dictada> leer() {
    var i = 0;
    while (i < _p.length) {
      final palabra = _p[i];
      if (palabra.clave.isEmpty) {
        _cerrar();
        i++;
        continue;
      }
      if (palabra.clave == 'por' && _clave(i + 1) == 'favor') {
        _cerrar();
        i += 2;
        continue;
      }
      if (palabra.clave == 'y' || palabra.clave == 'e') {
        _cerrar();
        i++;
        continue;
      }
      final trasEnlace = _nombre.isNotEmpty && _enlaces.contains(_clave(i - 1));
      final medida = trasEnlace ? null : _leerMedida(i);
      if (medida != null) {
        i = medida.fin;
        final conDe = _clave(i) == 'de';
        final alFinal =
            _clave(i).isEmpty || _clave(i) == 'y' || _clave(i) == 'e';
        // "tomates dos kilos", "leche 2": la cantidad va detrás del nombre.
        if (_nombre.isNotEmpty &&
            _medida == null &&
            !conDe &&
            (medida.explicita || alFinal)) {
          _medida = medida;
          _cerrar();
        } else {
          _cerrar();
          _medida = medida;
          if (conDe) i++;
        }
        continue;
      }
      if (_nombre.isNotEmpty || !_relleno.contains(palabra.clave)) {
        _nombre.add(palabra.texto);
      }
      i++;
    }
    _cerrar();
    return _resultado;
  }

  void _cerrar() {
    while (_nombre.isNotEmpty && _relleno.contains(clave(_nombre.last))) {
      _nombre.removeLast();
    }
    // Números que no son una cantidad válida, como "0".
    if (!_nombre.any((n) => n.contains(RegExp(r'\p{L}', unicode: true)))) {
      _nombre.clear();
    }
    // Una cantidad sin nombre espera al producto: "dos, eh, leches".
    if (_nombre.isEmpty) return;
    final nombres = _vocabulario.separar(_nombre);
    // Al decir "dos leches pan", la cantidad es solo del primero.
    for (final (i, nombre) in nombres.indexed) {
      final m = i == 0 ? _medida : null;
      _resultado.add(Dictada(nombre, cantidad: m?.cantidad, unidad: m?.unidad));
    }
    _nombre.clear();
    _medida = null;
  }

  /// Lee en [i] algo como "2", "medio kilo", "kilo y medio", "una docena".
  _Medida? _leerMedida(int i) {
    final inicio = i;
    double? n;
    if (_clave(i) == 'cuarto' &&
        _clave(i + 1) == 'y' &&
        _clave(i + 2) == 'mitad') {
      return _peso(0.375, i + 3);
    }
    if (_clave(i) == 'medio' || _clave(i) == 'media') {
      n = 0.5;
      i++;
      // "media docena", "medio kilo"; "medio pollo" también es válido.
    } else {
      final numero = _leerNumero(i);
      if (numero != null) (n, i) = numero;
    }

    if (_clave(i) == 'cuarto' || _clave(i) == 'cuartos') {
      if (n != null || _clave(i + 1) == 'de') {
        final cantidad = (n ?? 1) / 4;
        if (_clave(i + 1) == 'y' && _clave(i + 2) == 'mitad') {
          return _peso(0.375, i + 3);
        }
        final j = _clave(i + 1) == 'de' ? i + 2 : i + 1;
        if (_unidades[_clave(j)] case (final u, final factor)) {
          return _medir(cantidad * factor, u, j + 1);
        }
        // "un cuarto de jamón": en la compra, un cuarto es de kilo.
        return _peso(cantidad, i + 1);
      }
    }

    final unidad = _unidades[_clave(i)];
    // Una letra suelta solo es unidad detrás de un número.
    if (unidad != null && (n != null || _clave(i).length > 2)) {
      final (u, factor) = unidad;
      i++;
      var cantidad = n ?? 1;
      if (_clave(i) == 'y') {
        final extra = switch (_clave(i + 1)) {
          'medio' || 'media' => 0.5,
          'cuarto' => 0.25,
          _ => null,
        };
        // "un kilo y medio pollo" es ambiguo: se entiende kilo y medio.
        if (extra != null) {
          cantidad += extra;
          i += 2;
        } else if (_clave(i + 1) == 'un' && _clave(i + 2) == 'cuarto') {
          cantidad += 0.25;
          i += 3;
        }
      }
      return _medir(cantidad * factor, u, i);
    }
    if (n == null || i == inicio) return null;
    return (
      cantidad: sumar(0, n),
      unidad: Unidad.unidad,
      explicita: false,
      fin: i,
    );
  }

  _Medida _peso(double kilos, int fin) => _medir(kilos, Unidad.kilo, fin);

  _Medida _medir(double cantidad, Unidad unidad, int fin) =>
      (cantidad: sumar(0, cantidad), unidad: unidad, explicita: true, fin: fin);

  /// Número en cifras o en palabras, y la posición siguiente.
  (double, int)? _leerNumero(int i) {
    if (_cifra(_p[i].texto) case final n?) return (n, i + 1);
    var n = _numeros[_clave(i)];
    if (n == null) return null;
    i++;
    while (true) {
      final siguiente = _numeros[_clave(i)];
      if (siguiente == null) {
        // "treinta y dos"
        final tras = _numeros[_clave(i + 1)];
        if (_clave(i) == 'y' &&
            tras != null &&
            tras < 10 &&
            n! % 100 >= 30 &&
            n % 10 == 0) {
          n += tras;
          i += 2;
          continue;
        }
        return (n!, i);
      }
      // "ciento veinte" suma y "dos mil" multiplica; "dos tres" son dos cosas.
      if (siguiente == 1000 && n! < 1000) {
        n *= 1000;
      } else if (n! >= 100 && n % 100 == 0 && siguiente < 100) {
        n += siguiente;
      } else {
        return (n, i);
      }
      i++;
    }
  }
}

/// Reconoce nombres sin distinguir singular de plural.
class _Vocabulario {
  _Vocabulario(Iterable<String> conocidos) {
    for (final nombre in conocidos.followedBy(productosComunes)) {
      final formas = [
        for (final p in clave(nombre).split('_'))
          if (p.isNotEmpty) _formas(p),
      ];
      if (formas.isNotEmpty) _nombres.add((nombre, formas));
    }
  }

  final _nombres = <(String, List<Set<String>>)>[];

  /// "nueces" → {nueces, nuece, nuec, nuez}. Dos palabras son la misma si
  /// comparten alguna forma.
  static Set<String> _formas(String p) => {
    p,
    if (p.length > 3 && p.endsWith('s')) p.substring(0, p.length - 1),
    if (p.length > 4 && p.endsWith('es')) p.substring(0, p.length - 2),
    if (p.length > 4 && p.endsWith('ces')) '${p.substring(0, p.length - 3)}z',
  };

  String? _buscar(List<Set<String>> palabras) {
    for (final (nombre, formas) in _nombres) {
      if (formas.length != palabras.length) continue;
      var igual = true;
      for (var i = 0; igual && i < formas.length; i++) {
        igual = formas[i].any(palabras[i].contains);
      }
      if (igual) return nombre;
    }
    return null;
  }

  /// Devuelve un solo nombre salvo que *todas* las palabras formen productos
  /// conocidos: así "pan integral" no se parte por conocer "pan".
  List<String> separar(List<String> dichas) {
    // "Coca-Cola" son dos palabras al comparar.
    final palabras = [
      for (final d in dichas)
        for (final p in clave(d).split('_')) _formas(p),
    ];
    if (_buscar(palabras) case final nombre?) return [nombre];
    final encontrados = <String>[];
    var i = 0;
    while (i < palabras.length) {
      String? nombre;
      var fin = palabras.length;
      while (fin > i && nombre == null) {
        nombre = _buscar(palabras.sublist(i, fin));
        if (nombre == null) fin--;
      }
      if (nombre == null) return [_mayuscula(dichas.join(' '))];
      encontrados.add(nombre);
      i = fin;
    }
    return encontrados;
  }

  static String _mayuscula(String t) =>
      t.substring(0, 1).toUpperCase() + t.substring(1);
}
