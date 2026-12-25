import '../modelo/unidad.dart';

const cantidadMaxima = 99999.0;

double _redondear(double n) => (n * 1000).roundToDouble() / 1000;

double sumar(double cantidad, double otra) {
  final total = _redondear(cantidad + otra);
  return total > cantidadMaxima ? cantidadMaxima : total;
}

/// Resta un paso sin llegar nunca a cero.
double restarPaso(double cantidad, Unidad unidad) {
  final resto = _redondear(cantidad - unidad.paso);
  return resto > 0 ? resto : cantidad;
}

/// "2", "1,5"...
String formatearCantidad(double cantidad) {
  final n = _redondear(cantidad);
  final texto = n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toString();
  return texto.replaceAll('.', ',');
}

/// Acepta coma o punto decimal. `null` si no es una cantidad válida.
double? leerCantidad(String texto) {
  final n = double.tryParse(texto.trim().replaceAll(',', '.'));
  if (n == null || !n.isFinite) return null;
  final redondeado = _redondear(n);
  return redondeado > 0 && redondeado <= cantidadMaxima ? redondeado : null;
}
