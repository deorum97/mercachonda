import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'dictado.dart';

/// Dictado con el reconocimiento de voz del propio móvil, sin coste.
class DictadoMovil implements Dictado {
  DictadoMovil({SpeechToText? voz}) : _voz = voz ?? SpeechToText();

  static const _silencio = Duration(seconds: 4);
  static const _maximo = Duration(minutes: 1);
  static const _esperaFinal = Duration(seconds: 3);

  final SpeechToText _voz;

  void Function(FalloVoz?)? _alTerminar;
  Timer? _limite;
  String _texto = '';

  @override
  Future<void> empezar({
    required void Function(String texto) alOir,
    required void Function(FalloVoz? fallo) alTerminar,
  }) async {
    _limite?.cancel();
    _texto = '';
    _alTerminar = alTerminar;
    // Si se cancela o se vuelve a empezar durante las esperas, esto cambia.
    bool vigente() => identical(_alTerminar, alTerminar);
    try {
      // El paquete solo guarda los avisos de la primera llamada; por eso van a
      // métodos de esta clase y no a los argumentos.
      final lista = await _voz.initialize(
        onError: _alFallar,
        onStatus: _alCambiar,
        options: [SpeechToText.androidNoBluetooth],
      );
      if (!vigente()) return;
      if (!lista) {
        final permiso = await _voz.hasPermission;
        if (vigente()) {
          _terminar(permiso ? FalloVoz.noDisponible : FalloVoz.sinPermiso);
        }
        return;
      }
      final idioma = await _idioma();
      if (!vigente()) return;
      await _voz.listen(
        onResult: (resultado) {
          if (!vigente()) return;
          _texto = resultado.recognizedWords;
          alOir(_texto);
        },
        listenOptions: SpeechListenOptions(
          localeId: idioma,
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: true,
          pauseFor: _silencio,
          listenFor: _maximo,
        ),
      );
    } on PlatformException catch (error) {
      debugPrint('El dictado no arranca: $error');
      if (vigente()) {
        _terminar(
          error.code == 'recognizerNotAvailable'
              ? FalloVoz.noDisponible
              : FalloVoz.otro,
        );
      }
    } on ListenFailedException catch (error) {
      debugPrint('El dictado no arranca: $error');
      if (vigente()) _terminar(FalloVoz.otro);
    }
  }

  @override
  Future<void> parar() async {
    // Algunos reconocedores no avisan al parar sin haber oído nada.
    _limite = Timer(_esperaFinal, () => _terminar(null));
    await _voz.stop();
  }

  @override
  Future<void> cancelar() async {
    _limite?.cancel();
    _alTerminar = null;
    await _voz.cancel();
  }

  /// El español del móvil si lo es; si no, el de España.
  Future<String> _idioma() async {
    final sistema = PlatformDispatcher.instance.locale;
    final region = sistema.languageCode == 'es' ? sistema.countryCode : null;
    final buscado = 'es_${region ?? 'ES'}';
    final ids = [for (final l in await _voz.locales()) l.localeId];
    String normal(String id) => id.replaceAll('-', '_').toLowerCase();
    for (final id in ids) {
      if (normal(id) == buscado.toLowerCase()) return id;
    }
    for (final id in ids) {
      if (normal(id).startsWith('es')) return id;
    }
    // Hay móviles que no dan la lista completa de idiomas.
    return buscado;
  }

  void _alCambiar(String estado) {
    if (estado == SpeechToText.doneStatus) _terminar(null);
  }

  void _alFallar(SpeechRecognitionError error) {
    debugPrint('Fallo del dictado: ${error.errorMsg}');
    _terminar(switch (error.errorMsg) {
      'error_no_match' || 'error_speech_timeout' => FalloVoz.nadaOido,
      'error_permission' => FalloVoz.sinPermiso,
      'error_network' ||
      'error_network_timeout' ||
      'error_server' ||
      'error_server_disconnected' => FalloVoz.sinConexion,
      'error_language_not_supported' ||
      'error_language_unavailable' => FalloVoz.noDisponible,
      _ => FalloVoz.otro,
    });
  }

  /// Si ya se había entendido algo, se aprovecha aunque haya fallado después.
  void _terminar(FalloVoz? fallo) {
    _limite?.cancel();
    final avisar = _alTerminar;
    _alTerminar = null;
    avisar?.call(_texto.trim().isEmpty ? fallo ?? FalloVoz.nadaOido : null);
  }
}
