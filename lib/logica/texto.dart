import 'package:uuid/uuid.dart';

/// Identificadores propios, para no depender de los de Firebase.
String nuevoId() => const Uuid().v4();

/// Quita los espacios sobrantes.
String limpiar(String texto) => texto.trim().replaceAll(RegExp(r'\s+'), ' ');

const _acentos = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
};

/// Forma de comparar nombres sin distinguir mayúsculas, acentos ni signos:
/// "Jamón  York" y "jamon york" dan "jamon_york".
///
/// También es el id del producto en la base de datos, así que nunca contiene
/// "/". Puede quedar vacía si el texto no tiene letras ni números.
String clave(String texto) => texto
    .toLowerCase()
    .split('')
    .map((c) => _acentos[c] ?? c)
    .join()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '_')
    .replaceAll(RegExp(r'^_+|_+$'), '');
