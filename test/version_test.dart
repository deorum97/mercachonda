import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mercachonda/version/actualizaciones_github.dart';
import 'package:mercachonda/version/version.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('las novedades van dentro de la app', () async {
    expect(await ActualizacionesGitHub().historial(), isNotEmpty);
  });

  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'Mercachonda',
      packageName: 'x',
      version: '1.9.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  test('leer y comparar versiones', () {
    expect('${Version.leer('v1.10.0')}', '1.10.0');
    for (final mala in ['', 'apk-4', '1.2', 'v1.2.3-beta']) {
      expect(Version.leer(mala), isNull, reason: mala);
    }
    expect(
      Version.leer('1.10.0')!.compareTo(Version.leer('1.9.9')!),
      greaterThan(0),
    );
  });

  test('solo las versiones más nuevas, ordenadas', () async {
    late Uri pedida;
    final github = ActualizacionesGitHub(
      cliente: MockClient((peticion) async {
        pedida = peticion.url;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              for (final v in ['1.9.0', '1.9.1', '1.10.0', 'rara'])
                {
                  'version': v,
                  'novedades': ['Añade ñ en $v'],
                },
            ]),
          ),
          200,
        );
      }),
    );
    final nuevas = await github.pendientes();
    expect(pedida.host, 'github.com');
    expect(nuevas.map((p) => '${p.version}'), ['1.10.0', '1.9.1']);
    expect(nuevas.first.novedades, ['Añade ñ en 1.10.0']);
  });

  group('descargar', () {
    late Directory temporal;
    late File apk;
    setUp(() {
      temporal = Directory.systemTemp.createTempSync('mercachonda');
      apk = File('${temporal.path}/actualizacion/mercachonda-2.0.0.apk');
    });
    tearDown(() => temporal.deleteSync(recursive: true));

    final peticiones = <Uri>[];
    ActualizacionesGitHub github({int estado = 200, int total = 4}) =>
        ActualizacionesGitHub(
          temporal: () async => temporal,
          cliente: MockClient.streaming((peticion, _) async {
            peticiones.add(peticion.url);
            return http.StreamedResponse(
              Stream.fromIterable([
                [1, 2],
                [3, 4],
              ]),
              estado,
              contentLength: total,
            );
          }),
        );

    test('guarda el APK, informa y no lo descarga dos veces', () async {
      peticiones.clear();
      final vieja = File('${temporal.path}/actualizacion/mercachonda-1.0.0.apk')
        ..createSync(recursive: true);
      final avance = await github().descargar(const Version(2, 0, 0)).toList();
      expect(avance.map((d) => d.fraccion), [0.5, 1]);
      expect(apk.readAsBytesSync(), [1, 2, 3, 4]);
      expect(vieja.existsSync(), isFalse);
      await github().descargar(const Version(2, 0, 0)).drain<void>();
      expect(peticiones.single.path, endsWith('/v2.0.0/mercachonda.apk'));
    });

    test('un archivo incompleto o un error no se dan por buenos', () async {
      for (final malo in [github(total: 9), github(estado: 404)]) {
        await expectLater(
          malo.descargar(const Version(2, 0, 0)).drain<void>(),
          throwsA(isA<http.ClientException>()),
        );
        expect(apk.existsSync(), isFalse);
      }
    });
  });

  test('si no se puede limpiar, estar al día no es un error', () async {
    final github = ActualizacionesGitHub(
      temporal: () async => throw MissingPluginException(),
      cliente: MockClient((_) async => http.Response('[]', 200)),
    );
    expect(await github.pendientes(), isEmpty);
  });

  test('un error de GitHub se comunica', () {
    final github = ActualizacionesGitHub(
      cliente: MockClient((_) async => http.Response('{}', 404)),
    );
    expect(github.pendientes(), throwsA(isA<http.ClientException>()));
  });

  test('la versión actual tiene novedades y está en el README', () {
    final version = RegExp(
      r'^version: (\d+\.\d+\.\d+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())![1];
    final historial = leerNovedades(File('novedades.json').readAsStringSync());
    expect('${historial.first.version}', version);
    expect(historial.map((p) => p.novedades), everyElement(isNotEmpty));
    expect(
      File('README.md').readAsStringSync(),
      contains('/releases/tag/v$version)'),
    );
  });
}
