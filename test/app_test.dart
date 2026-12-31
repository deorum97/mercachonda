import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Filter;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercachonda/ajustes.dart';
import 'package:mercachonda/app.dart';
import 'package:mercachonda/datos/conexion_firebase.dart';
import 'package:mercachonda/datos/repositorio.dart';
import 'package:mercachonda/datos/repositorio_firebase.dart';
import 'package:mercachonda/datos/sesion.dart';
import 'package:mercachonda/modelo/articulo.dart';
import 'package:mercachonda/modelo/lista_compra.dart';
import 'package:mercachonda/modelo/producto.dart';
import 'package:mercachonda/modelo/unidad.dart';
import 'package:mercachonda/pantallas/tema.dart';
import 'package:mercachonda/version/actualizaciones.dart';
import 'package:mercachonda/version/version.dart';
import 'package:mercachonda/voz/dictado.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Un toque que cae sobre otro elemento debe hacer fallar el test.
  WidgetController.hitTestWarningShouldBeFatal = true;

  late FirebaseFirestore db;
  late RepositorioFirebase repo;

  late _DictadoFalso dictado;
  late _SesionFalsa sesion;
  late _ActualizacionesFalsas actualizaciones;

  late Ajustes ajustes;
  late StreamController<String> invitaciones;
  String? enlaceInicial;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ajustes = Ajustes();
    invitaciones = StreamController.broadcast();
    enlaceInicial = null;
    db = FakeFirebaseFirestore();
    repo = RepositorioFirebase(db, 'ana');
    dictado = _DictadoFalso();
    actualizaciones = _ActualizacionesFalsas();
    sesion = _SesionFalsa(repo)..actual = _ana;
  });

  Future<void> abrir(WidgetTester t) async {
    // Tamaño de un móvil pequeño, para detectar desbordamientos.
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MercachondaApp(
        conectar: () async => sesion,
        dictado: dictado,
        actualizaciones: actualizaciones,
        ajustes: ajustes,
        invitaciones: Stream.multi((oyente) {
          if (enlaceInicial case final codigo?) oyente.add(codigo);
          final escucha = invitaciones.stream.listen(oyente.add);
          oyente.onCancel = escucha.cancel;
        }),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> anadir(WidgetTester t, String nombre) async {
    await t.enterText(find.byType(TextField), nombre);
    await t.pump();
    await t.tap(find.byTooltip('Añadir a la lista'));
    await t.pumpAndSettle();
  }

  // Fuera del reloj simulado: dentro, esperar a un Stream no avanza.
  Future<List<Articulo>> articulos(WidgetTester t) async =>
      (await t.runAsync(() => repo.articulos('l1').first))!;

  Future<void> abrirCasa(WidgetTester t) async {
    await repo.crearLista('l1', 'Casa');
    await repo.guardarGrupos('l1', const [
      Grupo(id: 'f', nombre: 'Frutería', orden: 0),
    ]);
    await abrir(t);
    await t.tap(find.text('Casa'));
    await t.pumpAndSettle();
  }

  testWidgets('crear una lista y apuntar un producto', (t) async {
    await abrir(t);
    expect(find.text('Aún no tienes listas'), findsOneWidget);
    await t.tap(find.text('Nueva lista'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Mercadona');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('La lista está vacía'), findsOneWidget);
    await anadir(t, 'Leche');
    expect(find.text('Leche'), findsOneWidget);
    expect(find.text('1 ud.'), findsOneWidget);
  });

  testWidgets('el campo no se recrea al empezar a escribir', (t) async {
    await abrirCasa(t);
    final campo = t.state(find.byType(EditableText));
    await t.enterText(find.byType(TextField), 'L');
    await t.pump();
    expect(find.byTooltip('Quitar'), findsOneWidget);
    expect(t.state(find.byType(EditableText)), same(campo));
  });

  testWidgets('tachar y destachar', (t) async {
    await abrirCasa(t);
    await anadir(t, 'Pan');
    await t.tap(find.text('Pan'));
    await t.pumpAndSettle();
    expect(find.text('Cogido (1)'), findsOneWidget);
    expect(
      t.widget<Text>(find.text('Pan')).style?.decoration,
      TextDecoration.lineThrough,
    );
    await t.tap(find.text('Pan'));
    await t.pumpAndSettle();
    expect(find.text('Cogido (1)'), findsNothing);
  });

  testWidgets('encoger un grupo al tocar su nombre', (t) async {
    await abrirCasa(t);
    await t.runAsync(
      () => repo.crearArticulos('l1', const [
        Articulo(id: 'p', nombre: 'Peras', grupoId: 'f'),
        Articulo(id: 'u', nombre: 'Uvas', grupoId: 'f'),
        Articulo(id: 'n', nombre: 'Pan'),
      ]),
    );
    await t.pumpAndSettle();
    final abierta = t.getRect(find.text('Pan'));

    await t.tap(find.text('Frutería'));
    await t.pumpAndSettle();
    expect(find.text('Frutería (2)'), findsOneWidget);
    expect(find.text('Peras'), findsNothing);
    expect(find.text('Pan'), findsOneWidget);

    // Se recuerda al salir y volver.
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await t.tap(find.text('Casa'));
    await t.pumpAndSettle();
    expect(find.text('Peras'), findsNothing);

    await t.tap(find.text('Frutería (2)'));
    await t.pumpAndSettle();
    expect(find.text('Peras'), findsOneWidget);
    expect(find.text('Uvas'), findsOneWidget);
    expect(t.getRect(find.text('Pan')), abierta);

    // Lo cogido también, y al añadir a un grupo encogido se abre.
    await t.tap(find.text('Pan'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cogido (1)'));
    await t.pumpAndSettle();
    expect(find.text('Pan'), findsNothing);
    await t.tap(find.text('Frutería'));
    await t.pumpAndSettle();
    await anadir(t, 'peras');
    expect(find.text('Peras'), findsOneWidget);
    expect(find.text('Pan'), findsNothing);
  });

  testWidgets('repetir un producto suma, o lo reactiva si estaba cogido', (
    t,
  ) async {
    await abrirCasa(t);
    await anadir(t, 'Leche');
    await anadir(t, 'leche');
    expect((await articulos(t)).single.cantidad, 2);
    await t.tap(find.text('Leche'));
    await t.pumpAndSettle();
    await anadir(t, 'LECHE');
    final a = (await articulos(t)).single;
    expect((a.nombre, a.cantidad, a.cogido), ('Leche', 1.0, false));
  });

  testWidgets('cambiar cantidad con los botones', (t) async {
    await abrirCasa(t);
    await anadir(t, 'Pan');
    await t.tap(find.byTooltip('Añadir uno más'));
    await t.pumpAndSettle();
    expect(find.text('2 ud.'), findsOneWidget);
    await t.tap(find.byTooltip('Quitar'));
    await t.pumpAndSettle();
    expect(find.text('1 ud.'), findsOneWidget);
  });

  testWidgets('editar unidad y grupo, y recordarlos la próxima vez', (t) async {
    await abrirCasa(t);
    await anadir(t, 'Tomates');
    await t.longPress(find.text('Tomates'));
    await t.pumpAndSettle();
    await t.tap(find.text('ud.').last);
    await t.pumpAndSettle();
    await t.tap(find.text('kg').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Sin grupo').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Frutería').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Frutería'), findsOneWidget);
    expect(find.text('1 kg'), findsOneWidget);

    await t.drag(find.text('Tomates'), const Offset(-400, 0));
    await t.pumpAndSettle();
    expect(await articulos(t), isEmpty);
    await anadir(t, 'tomates');
    final a = (await articulos(t)).single;
    expect((a.unidad.codigo, a.grupoId), ('kg', 'f'));
  });

  testWidgets('poner precio, ver el total y recordarlo', (t) async {
    final precio = find.byKey(const ValueKey('precio'));
    await abrirCasa(t);
    await anadir(t, 'Leche');
    await anadir(t, 'Pan');
    expect(find.textContaining('Total'), findsNothing);
    await t.tap(find.byTooltip('Añadir uno más').first);
    await t.pumpAndSettle();
    await t.longPress(find.text('Leche'));
    await t.pumpAndSettle();
    await t.enterText(precio, 'x');
    await t.pump();
    expect(find.text('Escribe un precio como 1,20'), findsOneWidget);
    await t.enterText(precio, '0,95');
    await t.pump();
    expect(find.text('Total: 1,90 €'), findsOneWidget);
    await t.ensureVisible(find.text('Guardar'));
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('1,90 € · 0,95 €/ud.'), findsOneWidget);
    expect(find.text('Total: 1,90 €'), findsOneWidget);
    expect(find.text('1 sin precio'), findsOneWidget);

    // Cambiar la cantidad conserva el precio.
    await t.tap(find.byTooltip('Añadir uno más').first);
    await t.pumpAndSettle();
    expect(find.text('Total: 2,85 €'), findsOneWidget);

    await t.tap(find.text('Leche'));
    await t.pumpAndSettle();
    expect(find.text('Cogido: 2,85 € · 1 sin precio'), findsOneWidget);

    await t.drag(find.text('Leche'), const Offset(-400, 0));
    await t.pumpAndSettle();
    await anadir(t, 'leche');
    expect(find.text('Total: 0,95 €'), findsOneWidget);
  });

  testWidgets('borrar deslizando se puede deshacer', (t) async {
    await abrirCasa(t);
    await anadir(t, 'Pan');
    await t.drag(find.text('Pan'), const Offset(-400, 0));
    await t.pumpAndSettle();
    expect(find.text('Pan'), findsNothing);
    await t.tap(find.text('Deshacer'));
    await t.pumpAndSettle();
    expect(find.text('Pan'), findsOneWidget);
  });

  testWidgets('crear un código, enviarlo y quitar a quien entró', (t) async {
    final enviado = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/share'),
      (llamada) async {
        enviado.add((llamada.arguments as Map)['text'] as String);
        return 'dev.fluttercommunity.plus/share/unavailable';
      },
    );
    await abrirCasa(t);
    await t.tap(find.byTooltip('Compartir'));
    await t.pumpAndSettle();
    await t.tap(find.text('Crear código'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Ana');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Ana (tú)'), findsOneWidget);

    final invitacion = (await t.runAsync(() => repo.lista('l1').first))!
        .invitacion!;
    expect(find.text(invitacion.legible), findsOneWidget);
    await t.tap(find.text('Enviar invitación'));
    await t.pumpAndSettle();
    expect(enviado.single, contains(invitacion.enlace));

    await t.runAsync(
      () => RepositorioFirebase(db, 'bea').unirse(invitacion.codigo, 'Bea'),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Quitar a Bea'));
    await t.pumpAndSettle();
    await t.tap(find.text('Quitar'));
    await t.pumpAndSettle();
    expect(find.text('Bea'), findsNothing);
    expect(find.text('Crear código'), findsOneWidget);
  });

  testWidgets('unirse con un código, ver los cambios y salir', (t) async {
    final bea = RepositorioFirebase(db, 'bea');
    final codigo = (await t.runAsync(() async {
      await bea.crearLista('l2', 'Piso');
      await bea.invitar((await bea.lista('l2').first)!, 'Bea');
      return (await bea.lista('l2').first)!.invitacion!.codigo;
    }))!;
    await abrir(t);
    await t.tap(find.text('Unirme a una lista'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('nombre')), 'Ana');
    for (final (malo, aviso) in [
      ('hola', 'El código tiene 8'),
      ('ZZZZ-9999', 'no existe'),
    ]) {
      await t.enterText(find.byKey(const ValueKey('codigo')), malo);
      await t.tap(find.text('Entrar'));
      await t.pumpAndSettle();
      expect(find.textContaining(aviso), findsOneWidget);
    }
    await t.enterText(
      find.byKey(const ValueKey('codigo')),
      '${codigo.substring(0, 4)} ${codigo.substring(4)}'.toLowerCase(),
    );
    await t.tap(find.text('Entrar'));
    await t.pumpAndSettle();
    expect(find.text('La lista está vacía'), findsOneWidget);
    await bea.crearArticulos('l2', const [Articulo(id: 'x', nombre: 'Pan')]);
    await t.pumpAndSettle();
    expect(find.text('Pan'), findsOneWidget);

    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(find.text('Con Bea'), findsOneWidget);
    await t.tap(find.byTooltip('Opciones de Piso'));
    await t.pumpAndSettle();
    expect(find.text('Borrar'), findsNothing);
    await t.tap(find.text('Salir de la lista'));
    await t.pumpAndSettle();
    await t.tap(find.text('Salir'));
    await t.pumpAndSettle();
    expect(find.text('Aún no tienes listas'), findsOneWidget);
  });

  testWidgets('cambiar el nombre en el perfil llega a las listas', (t) async {
    await t.runAsync(() async {
      await repo.crearLista('l1', 'Casa');
      await repo.crearLista('l2', 'Sin compartir');
      await repo.invitar((await repo.lista('l1').first)!, 'Ana');
    });
    await abrir(t);
    await t.tap(find.byTooltip('Perfil'));
    await t.pumpAndSettle();
    expect(find.text('Ana'), findsOneWidget);
    Future<void> cambiar(String nombre) async {
      await t.tap(find.byTooltip('Cambiar nombre'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), nombre);
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
    }

    sesion.fallo = FalloSesion.sinConexion;
    await cambiar('Otra');
    expect(find.textContaining('Hace falta internet'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    sesion.fallo = null;
    await cambiar('Anita');
    expect(find.text('Anita'), findsOneWidget);
    final listas = (await t.runAsync(() => repo.listas().first))!;
    expect(listas.map((l) => l.nombres['ana']), ['Anita', null]);
  });

  testWidgets('elegir modo oscuro se aplica y se recuerda', (t) async {
    await abrir(t);
    await t.tap(find.byTooltip('Perfil'));
    await t.pumpAndSettle();
    await t.tap(find.text('Oscuro'));
    await t.pumpAndSettle();
    expect(
      Theme.of(t.element(find.text('Oscuro'))).brightness,
      Brightness.dark,
    );
    expect((await Ajustes.cargar()).value, ThemeMode.dark);
  });

  test('los textos se leen sobre todos los colores', () {
    double contraste(Color a, Color b) {
      final (x, y) = (a.computeLuminance(), b.computeLuminance());
      return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
    }

    for (final (brillo, tarjetas) in [
      (Brightness.light, ColorTarjeta.claros),
      (Brightness.dark, ColorTarjeta.oscuros),
    ]) {
      final colores = crearTema(brillo).colorScheme;
      for (final t in tarjetas) {
        for (final texto in [
          t.titulo,
          colores.onSurface,
          colores.onSurfaceVariant,
        ]) {
          expect(contraste(t.fondo, texto), greaterThan(4.5), reason: '$t');
        }
      }
    }
  });

  testWidgets('el nombre se pregunta solo la primera vez', (t) async {
    sesion.actual = const Usuario(id: 'ana', nombre: 'Ana García');
    await t.runAsync(() async {
      await repo.crearLista('l1', 'Casa');
      await repo.crearLista('l2', 'Playa');
    });
    await abrir(t);
    Future<void> crearCodigo(String lista) async {
      await t.tap(find.byTooltip('Opciones de $lista'));
      await t.pumpAndSettle();
      await t.tap(find.text('Compartir'));
      await t.pumpAndSettle();
      await t.tap(find.text('Crear código'));
      await t.pumpAndSettle();
    }

    await crearCodigo('Casa');
    expect(find.widgetWithText(TextField, 'Ana García'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'Anita');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    expect(find.text('Anita (tú)'), findsOneWidget);
    expect(sesion.actual?.nombre, 'Anita');

    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await crearCodigo('Playa');
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Anita (tú)'), findsOneWidget);
  });

  testWidgets('si se eligió en el perfil, al compartir no se pregunta', (
    t,
  ) async {
    await repo.crearLista('l1', 'Casa');
    await abrir(t);
    await t.tap(find.byTooltip('Perfil'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Cambiar nombre'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Ana');
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    // También al volver a abrir la app.
    await t.pumpWidget(const SizedBox());
    await abrir(t);
    await t.tap(find.text('Casa'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Compartir'));
    await t.pumpAndSettle();
    await t.tap(find.text('Crear código'));
    await t.pumpAndSettle();
    expect(find.text('Ana (tú)'), findsOneWidget);
  });

  group('enlace de invitación', () {
    late String codigo;
    setUp(() async {
      final bea = RepositorioFirebase(db, 'bea');
      await bea.crearLista('l2', 'Piso');
      await bea.invitar((await bea.lista('l2').first)!, 'Bea');
      codigo = (await bea.lista('l2').first)!.invitacion!.codigo;
    });

    testWidgets('al arrancar pide el nombre y abre la lista', (t) async {
      enlaceInicial = codigo;
      await abrir(t);
      expect(find.text('Te invitan a una lista'), findsOneWidget);
      expect(find.byKey(const ValueKey('codigo')), findsNothing);
      await t.enterText(find.byType(TextField), 'Ana');
      await t.tap(find.text('Entrar'));
      await t.pumpAndSettle();
      expect(find.text('Piso'), findsOneWidget);
      expect(find.text('La lista está vacía'), findsOneWidget);

      // Con la app abierta en una lista, y sin volver a escribir el nombre.
      invitaciones.add(codigo);
      await t.pumpAndSettle();
      expect(find.text('Te verán como "Ana".'), findsOneWidget);
      expect(sesion.actual?.nombre, 'Ana');
      await t.tap(find.text('Entrar'));
      await t.pumpAndSettle();
      expect(find.text('La lista está vacía'), findsOneWidget);
    });

    testWidgets('espera a que se entre en la cuenta', (t) async {
      sesion.actual = null;
      enlaceInicial = codigo;
      await abrir(t);
      expect(find.textContaining('Te invitan a una lista'), findsOneWidget);
      sesion.cambiar(_ana);
      await t.pumpAndSettle();
      expect(find.text('Te invitan a una lista'), findsOneWidget);
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(find.text('Aún no tienes listas'), findsOneWidget);
    });
  });

  testWidgets('crear un grupo, sin repetir nombres', (t) async {
    await abrirCasa(t);
    await t.tap(find.byTooltip('Grupos'));
    await t.pumpAndSettle();
    for (final nombre in ['Limpieza', 'fruteria']) {
      await t.tap(find.text('Nuevo grupo'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), nombre);
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
    }
    expect(find.text('Ya tienes el grupo "Frutería".'), findsOneWidget);
    final lista = await t.runAsync(() => repo.lista('l1').first);
    expect(lista!.grupos.map((g) => g.nombre), ['Frutería', 'Limpieza']);
  });

  testWidgets('si la lista se borra desde otro móvil, se avisa', (t) async {
    await abrirCasa(t);
    await repo.borrarLista('l1');
    await t.pumpAndSettle();
    expect(find.text('Ya no puedes ver esta lista'), findsOneWidget);
  });

  testWidgets('fallo de conexión: explica y deja reintentar', (t) async {
    var intentos = 0;
    await t.pumpWidget(
      MercachondaApp(
        conectar: () async => ++intentos == 1 ? throw Exception() : sesion,
        dictado: dictado,
        actualizaciones: actualizaciones,
        ajustes: ajustes,
        invitaciones: const Stream.empty(),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Reintentar'));
    await t.pumpAndSettle();
    expect(find.text('Mis listas'), findsOneWidget);
  });

  testWidgets('sin google-services.json se dice qué falta', (t) async {
    await t.pumpWidget(
      MercachondaApp(
        conectar: () async => throw FirebaseSinConfigurar(),
        dictado: dictado,
        actualizaciones: actualizaciones,
        ajustes: ajustes,
        invitaciones: const Stream.empty(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Falta configurar Firebase'), findsOneWidget);
  });

  group('cuenta', () {
    final correo = find.byKey(const ValueKey('correo'));
    final clave = find.byKey(const ValueKey('clave'));

    Future<void> tocar(WidgetTester t, String texto) async {
      await t.ensureVisible(find.text(texto));
      await t.tap(find.text(texto));
      await t.pumpAndSettle();
    }

    testWidgets('entrar con correo', (t) async {
      sesion.actual = null;
      await abrir(t);
      expect(find.text('Mis listas'), findsNothing);

      await tocar(t, 'Entrar');
      expect(find.text('Escribe un correo válido'), findsOneWidget);
      expect(sesion.llamadas, isEmpty);

      await t.enterText(correo, ' ana@example.com ');
      await t.enterText(clave, 'mala');
      sesion.fallo = FalloSesion.datosIncorrectos;
      await tocar(t, 'Entrar');
      expect(find.textContaining('no son correctos'), findsOneWidget);

      sesion.fallo = null;
      await t.enterText(clave, ' con espacios ');
      await tocar(t, 'Entrar');
      expect(sesion.llamadas.last, 'entrar ana@example.com  con espacios ');
      expect(find.text('Mis listas'), findsOneWidget);
    });

    testWidgets('crear cuenta exige una contraseña mínima', (t) async {
      sesion.actual = null;
      await abrir(t);
      await tocar(t, 'No tengo cuenta: crear una');
      await t.enterText(correo, 'ana@example.com');
      await t.enterText(clave, 'corta');
      await tocar(t, 'Crear cuenta');
      expect(find.text('Usa al menos 8 caracteres'), findsOneWidget);
      await t.enterText(clave, 'suficiente');
      await tocar(t, 'Crear cuenta');
      expect(sesion.llamadas, ['crear ana@example.com suficiente']);
      expect(find.text('Mis listas'), findsOneWidget);
    });

    testWidgets('entrar con Google', (t) async {
      sesion.actual = null;
      await abrir(t);
      await tocar(t, 'Continuar con Google');
      expect(sesion.llamadas, ['google']);
      expect(find.text('Mis listas'), findsOneWidget);
    });

    testWidgets('recuperar la contraseña pide antes el correo', (t) async {
      sesion.actual = null;
      await abrir(t);
      await tocar(t, 'He olvidado la contraseña');
      expect(sesion.llamadas, isEmpty);
      await t.enterText(correo, 'ana@example.com');
      await tocar(t, 'He olvidado la contraseña');
      expect(sesion.llamadas, ['recuperar ana@example.com']);
      expect(find.textContaining('le llegará un correo'), findsOneWidget);
    });

    testWidgets('cerrar sesión vuelve al acceso', (t) async {
      await abrir(t);
      await t.tap(find.byTooltip('Perfil'));
      await t.pumpAndSettle();
      expect(find.text('ana@example.com'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Cerrar sesión'), 100);
      await t.pumpAndSettle();
      await tocar(t, 'Cerrar sesión');
      await t.tap(find.widgetWithText(FilledButton, 'Cerrar sesión'));
      await t.pumpAndSettle();
      expect(find.text('Entrar'), findsOneWidget);
    });

    testWidgets('si la sesión caduca, se cierra la lista abierta', (t) async {
      await abrirCasa(t);
      sesion.cambiar(null);
      await t.pumpAndSettle();
      expect(find.text('Entrar'), findsOneWidget);
    });
  });

  group('versión nueva', () {
    const nueva = Publicada(Version(1, 2, 0), ['Compartir listas']);

    testWidgets('al día o sin conexión no molesta', (t) async {
      await abrir(t);
      expect(find.byType(AlertDialog), findsNothing);
      actualizaciones.nuevas = null;
      await t.pumpWidget(const SizedBox());
      await abrir(t);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('enseña las novedades, descarga e instala', (t) async {
      actualizaciones.nuevas = [
        nueva,
        const Publicada(Version(1, 1, 1), ['Arreglos de voz']),
      ];
      await abrir(t);
      expect(find.text('Nueva versión 1.2.0'), findsOneWidget);
      expect(find.text('Compartir listas'), findsOneWidget);
      expect(find.text('Arreglos de voz'), findsOneWidget);
      await t.tap(find.text('Actualizar'));
      await t.pump();

      actualizaciones.descarga.add(const Descarga(27000000, 54000000));
      await t.pump();
      await t.pump();
      expect(find.text('Descargando: 27,0 de 54,0 MB'), findsOneWidget);
      // Tocar fuera no la corta.
      await t.tapAt(const Offset(180, 10));
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(AlertDialog), findsOneWidget);

      await actualizaciones.descarga.close();
      await t.pumpAndSettle();
      expect(actualizaciones.instaladas, ['1.2.0']);
      // Por si hubo que dar permiso antes.
      await t.tap(find.text('Instalar'));
      await t.pumpAndSettle();
      expect(actualizaciones.instaladas, ['1.2.0', '1.2.0']);
      await t.tap(find.text('Cerrar'));
      await t.pumpAndSettle();
      expect(actualizaciones.no, isNull);
    });

    testWidgets('cancelar corta la descarga', (t) async {
      actualizaciones.nuevas = [nueva];
      await abrir(t);
      await t.tap(find.text('Actualizar'));
      await t.pump();
      expect(actualizaciones.descarga.hasListener, isTrue);
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(actualizaciones.descarga.hasListener, isFalse);
      expect(actualizaciones.instaladas, isEmpty);
      expect(actualizaciones.no, isNull);
    });

    testWidgets('si falla la descarga queda GitHub', (t) async {
      actualizaciones.nuevas = [nueva];
      await abrir(t);
      await t.tap(find.text('Actualizar'));
      await t.pump();
      actualizaciones.descarga.addError(Exception('corte'));
      await t.pumpAndSettle();
      expect(find.textContaining('No se ha podido actualizar'), findsOneWidget);
      expect(actualizaciones.instaladas, isEmpty);
      await t.tap(find.text('Abrir GitHub'));
      await t.pumpAndSettle();
      expect(actualizaciones.descargas, 1);
    });

    testWidgets('"Ahora no" calla esa versión, no la siguiente', (t) async {
      actualizaciones.nuevas = [nueva];
      await abrir(t);
      await t.tap(find.text('Ahora no'));
      await t.pumpAndSettle();
      expect(find.text('Mis listas'), findsOneWidget);
      expect(actualizaciones.descargas, 0);

      await t.pumpWidget(const SizedBox());
      await abrir(t);
      expect(find.byType(AlertDialog), findsNothing);

      // Desde el menú se puede cambiar de idea.
      await t.tap(find.byTooltip('Perfil'));
      await t.pumpAndSettle();
      await t.tap(find.text('Buscar actualizaciones'));
      await t.pumpAndSettle();
      expect(find.text('Nueva versión 1.2.0'), findsOneWidget);

      actualizaciones.nuevas = [
        const Publicada(Version(1, 3, 0), ['Otra cosa']),
      ];
      await t.pumpWidget(const SizedBox());
      await abrir(t);
      expect(find.text('Nueva versión 1.3.0'), findsOneWidget);
    });

    testWidgets('avisa también al volver a la app', (t) async {
      actualizaciones.nuevas = null;
      await abrir(t);
      expect(find.byType(AlertDialog), findsNothing);
      actualizaciones.nuevas = [nueva];
      for (final estado in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(estado);
      }
      await t.pumpAndSettle();
      expect(find.text('Nueva versión 1.2.0'), findsOneWidget);
    });

    testWidgets('tras actualizar cuenta los cambios una vez', (t) async {
      actualizaciones.ultimaVista = const Version(1, 0, 0);
      await abrir(t);
      expect(find.text('Novedades de la versión 1.1.0'), findsOneWidget);
      expect(find.text('Avisos'), findsOneWidget);
      expect(find.text('Listas'), findsNothing);
      await t.tap(find.text('Entendido'));
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await abrir(t);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('ver las novedades desde el perfil', (t) async {
      await abrir(t);
      await t.tap(find.byTooltip('Perfil'));
      await t.pumpAndSettle();
      await t.tap(find.text('Novedades'));
      await t.pumpAndSettle();
      expect(find.text('Avisos'), findsOneWidget);
      expect(find.text('Listas'), findsOneWidget);
    });

    testWidgets('buscar desde el menú estando al día', (t) async {
      await abrir(t);
      await t.tap(find.byTooltip('Perfil'));
      await t.pumpAndSettle();
      await t.tap(find.text('Buscar actualizaciones'));
      await t.pumpAndSettle();
      expect(find.text('Tienes la última versión (1.1.0).'), findsOneWidget);
    });
  });

  group('voz', () {
    Future<void> hablar(WidgetTester t, String frase) async {
      dictado.alOir(frase);
      await t.pump();
      dictado.alTerminar(null);
      await t.pumpAndSettle();
    }

    testWidgets('dictar, corregir y añadir', (t) async {
      await repo.recordarProducto(
        const Producto(
          nombre: 'Tomates',
          unidad: Unidad.kilo,
          grupo: 'Frutería',
        ),
      );
      await abrirCasa(t);
      await anadir(t, 'Leche');
      await t.tap(find.byTooltip('Añadir hablando'));
      await t.pumpAndSettle();
      expect(find.text('Te escucho'), findsOneWidget);

      dictado.alOir('dos leches');
      await t.pump();
      expect(find.text('dos leches'), findsOneWidget);
      await hablar(t, 'dos leches tomates y pan');
      // Todavía no se ha guardado nada.
      expect(await articulos(t), hasLength(1));
      expect(find.text('Añadir 3 productos'), findsOneWidget);

      await t.tap(find.byTooltip('Descartar Pan'));
      await t.pumpAndSettle();
      await t.tap(find.text('Decir más'));
      await t.pumpAndSettle();
      await hablar(t, 'una leche y huevos');
      await t.tap(find.text('Añadir 3 productos'));
      await t.pumpAndSettle();

      final guardados = {
        for (final a in await articulos(t))
          a.nombre: (a.cantidad, a.unidad, a.grupoId),
      };
      expect(guardados, {
        // La que había, más las dos y una dichas.
        'Leche': (4.0, Unidad.unidad, null),
        'Tomates': (1.0, Unidad.kilo, 'f'),
        'Huevos': (1.0, Unidad.unidad, null),
      });
    });

    testWidgets('explica los fallos y deja volver a hablar', (t) async {
      await abrirCasa(t);
      await t.tap(find.byTooltip('Añadir hablando'));
      await t.pumpAndSettle();
      dictado.alTerminar(FalloVoz.sinPermiso);
      await t.pumpAndSettle();
      expect(find.textContaining('no tiene permiso'), findsOneWidget);
      await t.tap(find.text('Volver a hablar'));
      await t.pumpAndSettle();
      await hablar(t, 'por favor');
      expect(find.text('No he entendido ningún producto.'), findsOneWidget);
    });

    testWidgets('una lista larga cabe en un móvil pequeño', (t) async {
      await abrirCasa(t);
      await t.tap(find.byTooltip('Añadir hablando'));
      await t.pumpAndSettle();
      await hablar(
        t,
        'pan leche huevos arroz café azúcar sal harina miel queso pollo '
        'atún uvas peras limones patatas',
      );
      expect(find.text('Añadir 16 productos'), findsOneWidget);
    });

    testWidgets('cerrar la hoja deja de escuchar', (t) async {
      await abrirCasa(t);
      await t.tap(find.byTooltip('Añadir hablando'));
      await t.pumpAndSettle();
      await t.tapAt(const Offset(180, 20));
      await t.pumpAndSettle();
      expect(dictado.cancelado, isTrue);
      expect(await articulos(t), isEmpty);
    });
  });
}

const _ana = Usuario(id: 'ana', correo: 'ana@example.com');

class _SesionFalsa implements Sesion {
  _SesionFalsa(this._repo);

  final Repositorio _repo;
  final _cambios = StreamController<Usuario?>.broadcast();
  final llamadas = <String>[];
  Usuario? actual;
  FalloSesion? fallo;

  void cambiar(Usuario? usuario) => _cambios.add(actual = usuario);

  Future<void> _anotar(String llamada, {bool entra = true}) async {
    llamadas.add(llamada);
    if (fallo case final f?) throw f;
    if (entra) cambiar(_ana);
  }

  @override
  Stream<Usuario?> get usuario async* {
    yield actual;
    yield* _cambios.stream;
  }

  @override
  Future<void> entrar(String correo, String clave) =>
      _anotar('entrar $correo $clave');

  @override
  Future<void> crearCuenta(String correo, String clave) =>
      _anotar('crear $correo $clave');

  @override
  Future<void> entrarConGoogle() => _anotar('google');

  @override
  Future<void> cambiarNombre(String nombre) async {
    if (fallo case final f?) throw f;
    cambiar(Usuario(id: _ana.id, correo: _ana.correo, nombre: nombre));
  }

  @override
  Future<void> recuperarClave(String correo) =>
      _anotar('recuperar $correo', entra: false);

  @override
  Future<void> salir() async => cambiar(null);

  @override
  Repositorio repositorio(Usuario usuario) => _repo;
}

class _ActualizacionesFalsas implements Actualizaciones {
  /// `null` simula que no hay conexión.
  List<Publicada>? nuevas = [];
  Version? no;
  Version? ultimaVista = const Version(1, 1, 0);
  int descargas = 0;
  final descarga = StreamController<Descarga>();
  final instaladas = <String>[];

  @override
  Stream<Descarga> descargar(Version version) => descarga.stream;

  @override
  Future<void> instalar(Version version) async => instaladas.add('$version');

  @override
  Future<Version> instalada() async => const Version(1, 1, 0);

  @override
  Future<List<Publicada>> pendientes() async =>
      nuevas ?? (throw Exception('sin conexión'));

  @override
  Future<List<Publicada>> historial() async => const [
    Publicada(Version(1, 1, 0), ['Avisos']),
    Publicada(Version(1, 0, 0), ['Listas']),
  ];

  @override
  Future<Version?> vista() async => ultimaVista;

  @override
  Future<void> marcarVista(Version version) async => ultimaVista = version;

  @override
  Future<Version?> rechazada() async => no;

  @override
  Future<void> rechazar(Version version) async => no = version;

  @override
  Future<bool> abrirDescarga() async {
    descargas++;
    return true;
  }
}

class _DictadoFalso implements Dictado {
  late void Function(String) alOir;
  late void Function(FalloVoz?) alTerminar;
  bool cancelado = false;

  @override
  Future<void> empezar({
    required void Function(String texto) alOir,
    required void Function(FalloVoz? fallo) alTerminar,
  }) async {
    this.alOir = alOir;
    this.alTerminar = alTerminar;
  }

  @override
  Future<void> parar() async => alTerminar(null);

  @override
  Future<void> cancelar() async => cancelado = true;
}
