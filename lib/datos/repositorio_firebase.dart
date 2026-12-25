import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../logica/texto.dart';
import '../modelo/articulo.dart';
import '../modelo/invitacion.dart';
import '../modelo/lista_compra.dart';
import '../modelo/producto.dart';
import '../modelo/unidad.dart';
import 'reintentos.dart';
import 'repositorio.dart';

typedef _Datos = Map<String, dynamic>;

class RepositorioFirebase implements Repositorio {
  RepositorioFirebase(this._db, this._usuarioId);

  final FirebaseFirestore _db;
  final String _usuarioId;

  /// Firestore admite 500 operaciones por lote.
  static const _maximoPorLote = 450;
  static const _espera = Duration(seconds: 15);

  CollectionReference<_Datos> get _listas => _db.collection('listas');

  CollectionReference<_Datos> get _invitaciones =>
      _db.collection('invitaciones');

  CollectionReference<_Datos> _articulos(String listaId) =>
      _listas.doc(listaId).collection('articulos');

  CollectionReference<_Datos> get _productos =>
      _db.collection('usuarios').doc(_usuarioId).collection('productos');

  @override
  Stream<List<ListaCompra>> listas() => _listas
      .where('miembros', arrayContains: _usuarioId)
      .snapshots()
      .map(
        (s) =>
            [for (final d in s.docs) _leerLista(d.id, d.data())]
              ..sort((a, b) => clave(a.nombre).compareTo(clave(b.nombre))),
      );

  @override
  Stream<ListaCompra?> lista(String listaId) => _listas
      .doc(listaId)
      .snapshots()
      .map((d) {
        final datos = d.data();
        return datos == null ? null : _leerLista(d.id, datos);
      })
      .transform(
        StreamTransformer.fromHandlers(
          handleError: (error, traza, salida) {
            // Es lo que llega cuando el dueño quita a este usuario.
            if (error is FirebaseException &&
                error.code == 'permission-denied') {
              salida.add(null);
            } else {
              salida.addError(error, traza);
            }
          },
        ),
      );

  @override
  Future<void> crearLista(String id, String nombre) => _listas.doc(id).set({
    'nombre': nombre,
    'duenoId': _usuarioId,
    'miembros': [_usuarioId],
    'grupos': <String, Object>{},
    'creado': FieldValue.serverTimestamp(),
    'modificado': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> renombrarLista(String listaId, String nombre) => _listas
      .doc(listaId)
      .update({'nombre': nombre, 'modificado': FieldValue.serverTimestamp()});

  @override
  Future<void> borrarLista(String listaId) async {
    final articulos = await _articulos(listaId).get();
    final codigo = (await _listas.doc(listaId).get())
        .data()?['invitacion']?['codigo'];
    // La lista va la última: las reglas la consultan para dejar borrar lo demás.
    await _porLotes([
      for (final d in articulos.docs) d.reference,
      if (codigo is String) _invitaciones.doc(codigo),
      _listas.doc(listaId),
    ], (lote, ref) => lote.delete(ref));
  }

  @override
  Future<void> invitar(ListaCompra lista, String nombre) =>
      _conConexion(() async {
        final ref = _listas.doc(lista.id);
        // Falla enseguida si no hay conexión, sin dejar el cambio en cola.
        await ref.get(const GetOptions(source: Source.server));
        final nueva = Invitacion.nueva();
        final caduca = Timestamp.fromDate(nueva.caduca);
        final lote = _db.batch();
        _borrarCodigo(lote, lista);
        lote
          ..set(_invitaciones.doc(nueva.codigo), {
            'listaId': lista.id,
            'creadoPor': _usuarioId,
            'caduca': caduca,
          })
          ..update(ref, {
            'invitacion': {'codigo': nueva.codigo, 'caduca': caduca},
            'nombres.$_usuarioId': nombre,
            'modificado': FieldValue.serverTimestamp(),
          });
        await lote.commit();
      });

  @override
  Future<void> anularInvitacion(ListaCompra lista) {
    final lote = _db.batch();
    _borrarCodigo(lote, lista);
    lote.update(_listas.doc(lista.id), {
      'invitacion': FieldValue.delete(),
      'modificado': FieldValue.serverTimestamp(),
    });
    return lote.commit();
  }

  @override
  Future<String> unirse(String codigo, String nombre) => _conConexion(() async {
    const servidor = GetOptions(source: Source.server);
    final datos = (await _invitaciones.doc(codigo).get(servidor)).data();
    if (datos == null) throw FalloCompartir.codigoNoValido;
    final listaId = datos['listaId'] as String;
    final ref = _listas.doc(listaId);
    if (await _soyMiembro(ref)) return listaId;
    if ((datos['caduca'] as Timestamp).toDate().isBefore(DateTime.now())) {
      throw FalloCompartir.caducado;
    }
    await ref.update({
      'miembros': FieldValue.arrayUnion([_usuarioId]),
      'nombres.$_usuarioId': nombre,
      // Las reglas comprueban que es el código vigente de la lista.
      'entradas.$_usuarioId': codigo,
      'modificado': FieldValue.serverTimestamp(),
    });
    return listaId;
  }, rechazado: FalloCompartir.codigoNoValido);

  Future<bool> _soyMiembro(DocumentReference<_Datos> lista) async {
    try {
      final datos = await lista.get(const GetOptions(source: Source.server));
      if (!datos.exists) throw FalloCompartir.codigoNoValido;
      return (datos.data()!['miembros'] as List).contains(_usuarioId);
    } on FirebaseException catch (error) {
      // Quien no es miembro no puede leerla.
      if (error.code == 'permission-denied') return false;
      rethrow;
    }
  }

  @override
  Future<void> cambiarNombre(String nombre) async {
    final listas = await _listas
        .where('miembros', arrayContains: _usuarioId)
        .get();
    await _porLotes(
      [
        for (final d in listas.docs)
          if ((d.data()['nombres'] as Map?)?.containsKey(_usuarioId) ?? false)
            d.reference,
      ],
      (lote, ref) => lote.update(ref, {
        'nombres.$_usuarioId': nombre,
        'modificado': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> salirDeLista(String listaId) =>
      _listas.doc(listaId).update(_sin(_usuarioId));

  @override
  Future<void> quitarMiembro(ListaCompra lista, String miembro) {
    final lote = _db.batch();
    _borrarCodigo(lote, lista);
    lote.update(_listas.doc(lista.id), {
      ..._sin(miembro),
      'invitacion': FieldValue.delete(),
    });
    return lote.commit();
  }

  static _Datos _sin(String miembro) => {
    'miembros': FieldValue.arrayRemove([miembro]),
    'nombres.$miembro': FieldValue.delete(),
    'entradas.$miembro': FieldValue.delete(),
    'modificado': FieldValue.serverTimestamp(),
  };

  void _borrarCodigo(WriteBatch lote, ListaCompra lista) {
    if (lista.invitacion case final anterior?) {
      lote.delete(_invitaciones.doc(anterior.codigo));
    }
  }

  static Future<T> _conConexion<T>(
    Future<T> Function() accion, {
    FalloCompartir rechazado = FalloCompartir.otro,
  }) async {
    try {
      return await accion().timeout(_espera);
    } on FalloCompartir {
      rethrow;
    } on TimeoutException {
      throw FalloCompartir.sinConexion;
    } on FirebaseException catch (error) {
      debugPrint('Fallo al compartir: ${error.code}');
      throw switch (error.code) {
        'unavailable' || 'deadline-exceeded' => FalloCompartir.sinConexion,
        'permission-denied' || 'not-found' => rechazado,
        _ => FalloCompartir.otro,
      };
    }
  }

  // Se escribe cada grupo por separado (los ids son UUID, sin puntos) para que
  // dos personas puedan cambiar grupos distintos a la vez.
  @override
  Future<void> guardarGrupos(String listaId, List<Grupo> grupos) =>
      _listas.doc(listaId).update({
        for (final g in grupos)
          'grupos.${g.id}': {'nombre': g.nombre, 'orden': g.orden},
        'modificado': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> borrarGrupo(String listaId, String grupoId) =>
      _listas.doc(listaId).update({
        'grupos.$grupoId': FieldValue.delete(),
        'modificado': FieldValue.serverTimestamp(),
      });

  @override
  Stream<List<Articulo>> articulos(String listaId) => conReintentos(
    () => _articulos(listaId).snapshots(),
    recuperable: (e) => e is FirebaseException && e.code == 'permission-denied',
  ).map((s) => [for (final d in s.docs) _leerArticulo(d.id, d.data())]);

  @override
  Future<void> crearArticulos(String listaId, List<Articulo> articulos) =>
      _porLotes(articulos, (lote, a) {
        final creado = a.creado;
        lote.set(_articulos(listaId).doc(a.id), {
          ..._editable(a),
          'precioCentimos': ?a.precio,
          'cogido': a.cogido,
          'anadidoPor': a.anadidoPor ?? _usuarioId,
          'creado': creado == null
              ? FieldValue.serverTimestamp()
              : Timestamp.fromDate(creado),
        });
      });

  @override
  Future<void> editarArticulo(String listaId, Articulo articulo) =>
      _articulos(listaId).doc(articulo.id).update({
        ..._editable(articulo),
        'precioCentimos': articulo.precio ?? FieldValue.delete(),
      });

  @override
  Future<void> marcarArticulos(String listaId, List<String> ids, bool cogido) =>
      _porLotes(
        ids,
        (lote, id) => lote.update(_articulos(listaId).doc(id), {
          'cogido': cogido,
          'modificado': FieldValue.serverTimestamp(),
        }),
      );

  @override
  Future<void> borrarArticulos(String listaId, List<String> ids) =>
      _porLotes(ids, (lote, id) => lote.delete(_articulos(listaId).doc(id)));

  @override
  Stream<Map<String, Producto>> productos() => _productos.snapshots().map(
    (s) => {
      for (final d in s.docs)
        d.id: Producto(
          nombre: d.data()['nombre'] as String,
          unidad: Unidad.desdeCodigo(d.data()['unidad']),
          grupo: d.data()['grupo'] as String?,
          precio: (d.data()['precioCentimos'] as num?)?.toInt(),
        ),
    },
  );

  @override
  Future<void> recordarProducto(Producto producto) =>
      _productos.doc(clave(producto.nombre)).set({
        'nombre': producto.nombre,
        'unidad': producto.unidad.codigo,
        'grupo': producto.grupo,
        'precioCentimos': ?producto.precio,
        'modificado': FieldValue.serverTimestamp(),
      });

  /// Todos los lotes se encolan a la vez: esperar a cada uno los dejaría a
  /// medias al trabajar sin cobertura. Firestore respeta el orden de envío.
  Future<void> _porLotes<T>(
    List<T> elementos,
    void Function(WriteBatch lote, T elemento) aplicar,
  ) {
    final envios = <Future<void>>[];
    for (var i = 0; i < elementos.length; i += _maximoPorLote) {
      final lote = _db.batch();
      for (final e in elementos.skip(i).take(_maximoPorLote)) {
        aplicar(lote, e);
      }
      envios.add(lote.commit());
    }
    return Future.wait(envios);
  }

  static _Datos _editable(Articulo a) => {
    'nombre': a.nombre,
    'cantidad': a.cantidad,
    'unidad': a.unidad.codigo,
    'grupoId': a.grupoId,
    'modificado': FieldValue.serverTimestamp(),
  };

  static ListaCompra _leerLista(String id, _Datos d) => ListaCompra(
    id: id,
    nombre: d['nombre'] as String,
    duenoId: d['duenoId'] as String,
    miembros: List<String>.from(d['miembros'] as List),
    nombres: Map<String, String>.from(d['nombres'] as Map? ?? const {}),
    invitacion: switch (d['invitacion']) {
      {'codigo': final String codigo, 'caduca': final Timestamp caduca} =>
        Invitacion(codigo: codigo, caduca: caduca.toDate()),
      _ => null,
    },
    grupos:
        [
          for (final MapEntry(:key, :value) in (d['grupos'] as Map).entries)
            Grupo(
              id: key as String,
              nombre: (value as Map)['nombre'] as String,
              orden: (value['orden'] as num).toInt(),
            ),
        ]..sort((a, b) {
          final orden = a.orden.compareTo(b.orden);
          return orden != 0 ? orden : a.id.compareTo(b.id);
        }),
    creado: (d['creado'] as Timestamp?)?.toDate(),
  );

  static Articulo _leerArticulo(String id, _Datos d) => Articulo(
    id: id,
    nombre: d['nombre'] as String,
    cantidad: (d['cantidad'] as num).toDouble(),
    unidad: Unidad.desdeCodigo(d['unidad']),
    grupoId: d['grupoId'] as String?,
    precio: (d['precioCentimos'] as num?)?.toInt(),
    cogido: d['cogido'] as bool,
    anadidoPor: d['anadidoPor'] as String?,
    creado: (d['creado'] as Timestamp?)?.toDate(),
  );
}
