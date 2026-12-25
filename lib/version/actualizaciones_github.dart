import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'actualizaciones.dart';
import 'version.dart';

/// Consulta la última Release del repositorio, que debe ser público.
class ActualizacionesGitHub implements Actualizaciones {
  ActualizacionesGitHub({http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  static const _repo = 'deorum97/mercachonda';
  static const _claveRechazada = 'version_rechazada';
  static const _claveVista = 'version_vista';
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
    // Es un archivo de la última Release. No se usa la API de GitHub porque
    // solo admite 60 consultas por hora y por IP, y en las redes móviles
    // muchas personas comparten la misma.
    final respuesta = await _cliente
        .get(
          Uri.https(
            'github.com',
            '/$_repo/releases/latest/download/novedades.json',
          ),
        )
        .timeout(_espera);
    if (respuesta.statusCode != 200) {
      throw http.ClientException('GitHub responde ${respuesta.statusCode}');
    }
    return leerNovedades(utf8.decode(respuesta.bodyBytes))
        .where((p) => p.version.compareTo(actual) > 0)
        .toList();
  }

  @override
  Future<List<Publicada>> historial() async =>
      leerNovedades(await rootBundle.loadString('novedades.json'));

  @override
  Future<Version?> vista() => _leer(_claveVista);

  @override
  Future<void> marcarVista(Version version) => _guardar(_claveVista, version);

  @override
  Future<Version?> rechazada() => _leer(_claveRechazada);

  @override
  Future<void> rechazar(Version version) => _guardar(_claveRechazada, version);

  Future<Version?> _leer(String clave) async {
    final datos = await SharedPreferences.getInstance();
    return Version.leer(datos.getString(clave) ?? '');
  }

  Future<void> _guardar(String clave, Version version) async {
    final datos = await SharedPreferences.getInstance();
    await datos.setString(clave, '$version');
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

/// Lee `novedades.json`, de la versión más nueva a la más antigua.
List<Publicada> leerNovedades(String json) => [
  for (final v in (jsonDecode(json) as List).cast<Map<String, dynamic>>())
    if (Version.leer(v['version'] as String) case final version?)
      Publicada(version, List<String>.from(v['novedades'] as List)),
]..sort((a, b) => b.version.compareTo(a.version));
