import 'package:flutter_test/flutter_test.dart';
import 'package:mercachonda/logica/cantidad.dart';
import 'package:mercachonda/logica/organizar.dart';
import 'package:mercachonda/logica/precio.dart';
import 'package:mercachonda/logica/texto.dart';
import 'package:mercachonda/modelo/articulo.dart';
import 'package:mercachonda/modelo/invitacion.dart';
import 'package:mercachonda/modelo/lista_compra.dart';
import 'package:mercachonda/modelo/producto.dart';
import 'package:mercachonda/modelo/unidad.dart';

void main() {
  test('clave ignora mayúsculas, acentos y signos, pero no la ñ', () {
    expect(clave('  Jamón   York '), 'jamon_york');
    expect(clave('Pan 1/2'), 'pan_1_2');
    expect(clave('Piña'), 'piña');
    expect(clave('¡¿?!'), '');
  });

  test('formatear y leer cantidades', () {
    expect(formatearCantidad(2), '2');
    expect(formatearCantidad(1.5), '1,5');
    expect(leerCantidad('1,5'), 1.5);
    expect(leerCantidad('0.25'), 0.25);
    for (final malo in ['', 'dos', '0', '-1', '100000', 'NaN', 'Infinity']) {
      expect(leerCantidad(malo), isNull, reason: malo);
    }
  });

  test('restar nunca llega a cero y sumar no pasa del máximo', () {
    expect(restarPaso(1, Unidad.unidad), 1);
    expect(restarPaso(2, Unidad.unidad), 1);
    expect(restarPaso(1, Unidad.kilo), 0.5);
    expect(sumar(0.1, 0.2), 0.3);
    expect(sumar(cantidadMaxima, 1), cantidadMaxima);
  });

  test('organizar agrupa, ordena y separa lo cogido', () {
    const grupos = [
      Grupo(id: 'fruta', nombre: 'Frutería', orden: 0),
      Grupo(id: 'casa', nombre: 'Limpieza', orden: 1),
    ];
    final r = organizar(grupos, [
      const Articulo(id: '1', nombre: 'Nuevo', grupoId: 'fruta'),
      Articulo(
        id: '2',
        nombre: 'Viejo',
        grupoId: 'fruta',
        creado: DateTime(2026),
      ),
      const Articulo(id: '3', nombre: 'Huérfano', grupoId: 'borrado'),
      const Articulo(id: '4', nombre: 'Cogido', grupoId: 'casa', cogido: true),
    ]);
    expect(r.pendientes.map((s) => s.grupo?.nombre), ['Frutería', null]);
    expect(r.pendientes.first.articulos.map((a) => a.nombre), [
      'Viejo',
      'Nuevo',
    ]);
    expect(r.cogidos.single.nombre, 'Cogido');
  });

  test('códigos de invitación', () {
    final nueva = Invitacion.nueva();
    expect(Invitacion.leerCodigo(nueva.legible), nueva.codigo);
    expect(nueva.vigente, isTrue);
    expect(Invitacion.leerCodigo(' abcd 2345 '), 'ABCD2345');
    for (final malo in ['', 'ABCD234', 'ABCD23456', 'ABCD-234O', 'ABCD/345']) {
      expect(Invitacion.leerCodigo(malo), isNull, reason: malo);
    }
  });

  test('enlaces de invitación', () {
    final nueva = Invitacion.nueva();
    String? leer(String enlace) => Invitacion.leerEnlace(Uri.parse(enlace));
    expect(leer(nueva.enlace), nueva.codigo);
    expect(leer('mercachonda://unirse/ABCD2345'), 'ABCD2345');
    for (final malo in [
      'mercachonda://unirse/',
      'mercachonda://otra/ABCD2345',
      'mercachonda://unirse/ABCD2345/mas',
      'https://example.com/mercachonda/unirse/#ABCD2345',
      'https://deorum97.github.io/mercachonda/unirse/',
    ]) {
      expect(leer(malo), isNull, reason: malo);
    }
  });

  test('leer y escribir precios', () {
    for (final (texto, centimos) in [
      ('1,20', 120),
      ('1.2', 120),
      ('3', 300),
      (' 0,95 € ', 95),
      ('19,99', 1999),
    ]) {
      expect(leerPrecio(texto), centimos, reason: texto);
    }
    for (final malo in ['', '0', '-1', '1,234', 'gratis', '1,2,3', '9999999']) {
      expect(leerPrecio(malo), isNull, reason: malo);
    }
    expect(formatearPrecio(5), '0,05 €');
    expect(formatearPrecio(12345), '123,45 €');
  });

  test('importes y total', () {
    expect(importe(1000, 300, Unidad.gramo), 300);
    expect(importe(199, 1.5, Unidad.kilo), 299);
    final total = Total.de(const [
      Articulo(id: '1', nombre: 'a', cantidad: 2, precio: 95),
      Articulo(id: '2', nombre: 'b', precio: 100, cogido: true),
      Articulo(id: '3', nombre: 'c'),
    ])!;
    expect((total.total, total.cogido, total.sinPrecio), (290, 100, 1));
    expect(Total.de(const [Articulo(id: '3', nombre: 'c')]), isNull);
  });

  test('el precio recordado solo vale para una unidad comparable', () {
    const queso = Producto(nombre: 'Queso', unidad: Unidad.kilo, precio: 1200);
    expect(precioRecordado(queso, Unidad.gramo), 1200);
    expect(precioRecordado(queso, Unidad.paquete), isNull);
  });

  test('un producto se repite solo si coincide también la unidad', () {
    const lista = [Articulo(id: '1', nombre: 'Leche', unidad: Unidad.litro)];
    expect(buscarRepetido(lista, 'LECHE', Unidad.litro)?.id, '1');
    expect(buscarRepetido(lista, 'leche', Unidad.unidad), isNull);
  });
}
