import '../modelo/articulo.dart';
import '../modelo/producto.dart';
import '../modelo/unidad.dart';

/// Los precios son céntimos enteros, para que las sumas sean exactas.
const precioMaximo = 9999999;

/// Acepta "1,2", "1.20" o "1,20 €". `null` si no es un precio válido.
int? leerPrecio(String texto) {
  final limpio = texto.replaceAll('€', '').trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,6}(\.\d{0,2})?$').hasMatch(limpio)) return null;
  final centimos = (double.parse(limpio) * 100).round();
  return centimos > 0 && centimos <= precioMaximo ? centimos : null;
}

/// 120 → "1,20"
String formatearCentimos(int centimos) =>
    '${centimos ~/ 100},${(centimos % 100).toString().padLeft(2, '0')}';

String formatearPrecio(int centimos) => '${formatearCentimos(centimos)} €';

/// Lo que cuesta [cantidad]. El precio es por [Unidad.base]: 300 g a 10 €/kg
/// son 3 €.
int importe(int precio, double cantidad, Unidad unidad) =>
    (precio * cantidad / unidad.enBase).round();

int? importeDe(Articulo a) => switch (a.precio) {
  null => null,
  final precio => importe(precio, a.cantidad, a.unidad),
};

/// Último precio del producto, si se puede aplicar a [unidad]: el precio por
/// kilo sirve para gramos, pero no para paquetes.
int? precioRecordado(Producto? producto, Unidad unidad) =>
    producto != null && producto.unidad.base == unidad.base
    ? producto.precio
    : null;

class Total {
  const Total({
    required this.total,
    required this.cogido,
    required this.sinPrecio,
  });

  /// `null` si ningún artículo tiene precio.
  static Total? de(Iterable<Articulo> articulos) {
    var (total, cogido, conPrecio, sinPrecio) = (0, 0, 0, 0);
    for (final a in articulos) {
      final cuesta = importeDe(a);
      if (cuesta == null) {
        sinPrecio++;
      } else {
        conPrecio++;
        total += cuesta;
        if (a.cogido) cogido += cuesta;
      }
    }
    return conPrecio == 0
        ? null
        : Total(total: total, cogido: cogido, sinPrecio: sinPrecio);
  }

  final int total;
  final int cogido;

  /// Artículos que no cuentan en el total.
  final int sinPrecio;
}
