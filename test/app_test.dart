import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mercachonda/app.dart';
import 'package:mercachonda/datos/conexion_firebase.dart';
import 'package:mercachonda/datos/repositorio_firebase.dart';
import 'package:mercachonda/modelo/articulo.dart';
import 'package:mercachonda/modelo/lista_compra.dart';

void main() {
  // Un toque que cae sobre otro elemento debe hacer fallar el test.
  WidgetController.hitTestWarningShouldBeFatal = true;

  late RepositorioFirebase repo;

  setUp(() => repo = RepositorioFirebase(FakeFirebaseFirestore(), 'ana'));

  Future<void> abrir(WidgetTester t) async {
    // Tamaño de un móvil pequeño, para detectar desbordamientos.
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MercachondaApp(conectar: () async => repo));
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
    expect(find.text('Esta lista ya no existe'), findsOneWidget);
  });

  testWidgets('fallo de conexión: explica y deja reintentar', (t) async {
    var intentos = 0;
    await t.pumpWidget(
      MercachondaApp(
        conectar: () async => ++intentos == 1 ? throw Exception() : repo,
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Reintentar'));
    await t.pumpAndSettle();
    expect(find.text('Mis listas'), findsOneWidget);
  });

  testWidgets('sin google-services.json se dice qué falta', (t) async {
    await t.pumpWidget(
      MercachondaApp(conectar: () async => throw FirebaseSinConfigurar()),
    );
    await t.pumpAndSettle();
    expect(find.text('Falta configurar Firebase'), findsOneWidget);
  });
}
