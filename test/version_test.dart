import 'dart:convert';
import 'dart:io';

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
