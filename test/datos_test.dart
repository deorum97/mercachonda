import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercachonda/datos/reintentos.dart';
import 'package:mercachonda/datos/repositorio.dart';
import 'package:mercachonda/datos/repositorio_firebase.dart';
import 'package:mercachonda/modelo/articulo.dart';
import 'package:mercachonda/modelo/lista_compra.dart';
import 'package:mercachonda/modelo/producto.dart';
import 'package:mercachonda/modelo/unidad.dart';

void main() {
  late FakeFirebaseFirestore db;
  late RepositorioFirebase repo;

  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = RepositorioFirebase(db, 'ana');
    await repo.crearLista('l1', 'Casa');
  });

  test('cada usuario ve solo las listas de las que es miembro', () async {
    await RepositorioFirebase(db, 'bea').crearLista('l2', 'De Bea');
    final listas = await repo.listas().first;
    expect(listas.map((l) => l.nombre), ['Casa']);
    expect(listas.single.duenoId, 'ana');
  });

  test('invitar, entrar una sola vez, quitar y no poder volver', () async {
    final bea = RepositorioFirebase(db, 'bea');
    Future<ListaCompra> casa() async => (await repo.lista('l1').first)!;
    await repo.invitar(await casa(), 'Ana');
    final primero = (await casa()).invitacion!.codigo;
    await repo.invitar(await casa(), 'Ana');
    final codigo = (await casa()).invitacion!.codigo;
    expect(bea.unirse(primero, 'Bea'), throwsA(FalloCompartir.codigoNoValido));
    expect(await bea.unirse(codigo, 'Bea'), 'l1');
    expect(await bea.unirse(codigo, 'Bea'), 'l1');
    expect((await casa()).miembros, ['ana', 'bea']);
    expect((await casa()).nombres, {'ana': 'Ana', 'bea': 'Bea'});

    await repo.quitarMiembro(await casa(), 'bea');
    expect((await casa()).miembros, ['ana']);
    expect((await casa()).nombres, {'ana': 'Ana'});
    expect(bea.unirse(codigo, 'Bea'), throwsA(FalloCompartir.codigoNoValido));
  });

  test(
    'un código caducado no vale, y borrar la lista borra el código',
    () async {
      await repo.invitar((await repo.lista('l1').first)!, 'Ana');
      final codigo = (await repo.lista('l1').first)!.invitacion!.codigo;
      await db.doc('invitaciones/$codigo').update({
        'caduca': Timestamp.fromDate(DateTime(2020)),
      });
      await expectLater(
        RepositorioFirebase(db, 'bea').unirse(codigo, 'Bea'),
        throwsA(FalloCompartir.caducado),
      );
      await repo.borrarLista('l1');
      expect((await db.collection('invitaciones').get()).docs, isEmpty);
    },
  );

  test('crear, renombrar, ordenar y borrar grupos', () async {
    await repo.guardarGrupos('l1', const [
      Grupo(id: 'a-1', nombre: 'Limpieza', orden: 1),
      Grupo(id: 'b-2', nombre: 'Fruta', orden: 0),
    ]);
    await repo.guardarGrupos('l1', const [
      Grupo(id: 'b-2', nombre: 'Frutería', orden: 0),
    ]);
    var lista = await repo.lista('l1').first;
    expect(lista!.grupos.map((g) => g.nombre), ['Frutería', 'Limpieza']);
    await repo.borrarGrupo('l1', 'b-2');
    lista = await repo.lista('l1').first;
    expect(lista!.grupos.single.nombre, 'Limpieza');
  });

  test('editar un artículo no cambia si está cogido', () async {
    await repo.crearArticulos('l1', const [Articulo(id: 'x', nombre: 'Pan')]);
    await repo.marcarArticulos('l1', ['x'], true);
    await repo.editarArticulo(
      'l1',
      const Articulo(
        id: 'x',
        nombre: 'Pan integral',
        cantidad: 1.5,
        unidad: Unidad.kilo,
      ),
    );
    final a = (await repo.articulos('l1').first).single;
    expect(
      (a.nombre, a.cantidad, a.unidad),
      ('Pan integral', 1.5, Unidad.kilo),
    );
    expect(a.cogido, isTrue);
    expect(a.anadidoPor, 'ana');
  });

  test('sin precio no se escribe el campo, y quitarlo lo borra', () async {
    Future<Map<String, dynamic>> guardado() async =>
        (await db.doc('listas/l1/articulos/x').get()).data()!;
    await repo.crearArticulos('l1', const [Articulo(id: 'x', nombre: 'Pan')]);
    expect(await guardado(), isNot(contains('precioCentimos')));
    await repo.editarArticulo(
      'l1',
      const Articulo(id: 'x', nombre: 'Pan', precio: 120),
    );
    expect((await repo.articulos('l1').first).single.precio, 120);
    await repo.editarArticulo('l1', const Articulo(id: 'x', nombre: 'Pan'));
    expect(await guardado(), isNot(contains('precioCentimos')));
  });

  test('borrar una lista grande borra también sus artículos', () async {
    await repo.crearArticulos('l1', [
      for (var i = 0; i < 460; i++) Articulo(id: '$i', nombre: 'Prod. $i'),
    ]);
    expect(await repo.articulos('l1').first, hasLength(460));
    await repo.borrarLista('l1');
    expect(await repo.lista('l1').first, isNull);
    expect(await repo.articulos('l1').first, isEmpty);
  });

  test('recuerda la unidad y el grupo de cada producto', () async {
    await repo.recordarProducto(
      const Producto(
        nombre: 'Plátanos',
        unidad: Unidad.kilo,
        grupo: 'Frutería',
      ),
    );
    final p = (await repo.productos().first)['platanos']!;
    expect(
      (p.nombre, p.unidad, p.grupo),
      ('Plátanos', Unidad.kilo, 'Frutería'),
    );
  });

  group('conReintentos', () {
    test('se vuelve a suscribir tras un error recuperable', () async {
      var veces = 0;
      final s = conReintentos(
        () => ++veces < 3 ? Stream<int>.error('denegado') : Stream.value(7),
        recuperable: (e) => e == 'denegado',
        espera: const Duration(milliseconds: 1),
      );
      expect(await s.first, 7);
      expect(veces, 3);
    });

    test('se rinde tras los intentos y ante otros errores', () async {
      var veces = 0;
      Stream<int> abrir() {
        veces++;
        return Stream.error('denegado');
      }

      await expectLater(
        conReintentos(
          abrir,
          recuperable: (_) => true,
          intentos: 2,
          espera: const Duration(milliseconds: 1),
        ).first,
        throwsA('denegado'),
      );
      expect(veces, 3);
      veces = 0;
      await expectLater(
        conReintentos(abrir, recuperable: (_) => false).first,
        throwsA('denegado'),
      );
      expect(veces, 1);
    });
  });
}
