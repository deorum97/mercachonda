import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'actualizaciones.dart';
import 'version.dart';

/// Consulta las Releases del repositorio, que debe ser público.
class ActualizacionesGitHub implements Actualizaciones {
  ActualizacionesGitHub({http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  static const _repo = 'deorum97/mercachonda';
  static const _claveRechazada = 'version_rechazada';
  static const _espera = Duration(seconds: 10);

  final http.Client _cliente;

  @override
  Future<Version> instalada() async {
    final texto = (await PackageInfo.fromPlatform()).version;
    return Version.leer(texto) ??
        (throw FormatException('Versión no válida', texto));
  }

  @override
  Future<List<Publicada>> pendientes() async {
    final actual = await instalada();
    final respuesta = await _cliente
        .get(
          Uri.https('api.github.com', '/repos/$_repo/releases', {
            'per_page': '30',
          }),
          headers: {'Accept': 'application/vnd.github+json'},
        )
        .timeout(_espera);
    if (respuesta.statusCode != 200) {
      throw http.ClientException('GitHub responde ${respuesta.statusCode}');
    }
    return leerPublicadas(utf8.decode(respuesta.bodyBytes))
        .where((p) => p.version.compareTo(actual) > 0)
        .toList();
  }

  @override
  Future<Version?> rechazada() async {
    final datos = await SharedPreferences.getInstance();
    return Version.leer(datos.getString(_claveRechazada) ?? '');
  }

  @override
  Future<void> rechazar(Version version) async {
    final datos = await SharedPreferences.getInstance();
    await datos.setString(_claveRechazada, '$version');
  }

  @override
  Future<bool> abrirDescarga() async {
    try {
      return await launchUrl(
        Uri.https('github.com', '/$_repo/releases/latest'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}

/// Lee la respuesta de GitHub, de la versión más nueva a la más antigua. Omite
/// los borradores, las de prueba y las que no llevan APK.
List<Publicada> leerPublicadas(String json) {
  final resultado = <Publicada>[];
  for (final r in (jsonDecode(json) as List).cast<Map<String, dynamic>>()) {
    final version = Version.leer(r['tag_name'] as String);
    final tieneApk = (r['assets'] as List).any(
      (a) => ((a as Map)['name'] as String).endsWith('.apk'),
    );
    if (version == null ||
        !tieneApk ||
        r['draft'] == true ||
        r['prerelease'] == true) {
      continue;
    }
    resultado.add(
      Publicada(version, [
        for (final linea in const LineSplitter().convert(
          r['body'] as String? ?? '',
        ))
          if (linea.startsWith('- ')) linea.substring(2).trim(),
      ]),
    );
  }
  return resultado..sort((a, b) => b.version.compareTo(a.version));
}
