import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mercachonda/version/actualizaciones_github.dart';
import 'package:mercachonda/version/version.dart';
import 'package:package_info_plus/package_info_plus.dart';

Map<String, Object?> release(
  String tag, {
  String? body = '- Algo',
  bool prueba = false,
  bool apk = true,
}) => {
  'tag_name': tag,
  'body': body,
  'draft': false,
  'prerelease': prueba,
  'assets': [
    if (apk) {'name': 'mercachonda.apk'},
  ],
};

void main() {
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

  test('solo las versiones más nuevas con APK, y sus novedades', () async {
    late Uri pedida;
    final github = ActualizacionesGitHub(
      cliente: MockClient((peticion) async {
        pedida = peticion.url;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              release('v1.9.0'),
              release('v1.9.1', body: null),
              release('v1.10.0', body: 'Hola\r\n- Añade ñ\r\n- Otra\r\n'),
              release('v2.0.0', prueba: true),
              release('v3.0.0', apk: false),
              release('apk-4'),
            ]),
          ),
          200,
        );
      }),
    );
    final nuevas = await github.pendientes();
    expect(pedida.host, 'api.github.com');
    expect(nuevas.map((p) => '${p.version}'), ['1.10.0', '1.9.1']);
    expect(nuevas.first.novedades, ['Añade ñ', 'Otra']);
    expect(nuevas.last.novedades, isEmpty);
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
    expect(
      File('novedades/$version.md').readAsLinesSync(),
      everyElement(startsWith('- ')),
    );
    expect(
      File('README.md').readAsStringSync(),
      contains('/releases/tag/v$version)'),
    );
  });
}
