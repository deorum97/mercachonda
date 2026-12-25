import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mercachonda/voz/dictado.dart';
import 'package:mercachonda/voz/dictado_movil.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text_platform_interface/speech_to_text_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Plataforma movil;
  late DictadoMovil dictado;
  late List<String> oido;
  late List<FalloVoz?> finales;

  setUp(() {
    SpeechToTextPlatform.instance = movil = _Plataforma();
    // ignore: invalid_use_of_visible_for_testing_member
    dictado = DictadoMovil(voz: SpeechToText.withMethodChannel());
    oido = [];
    finales = [];
  });

  Future<void> empezar() =>
      dictado.empezar(alOir: oido.add, alTerminar: finales.add);

  void decir(String texto, {required bool fin}) => movil.onTextRecognition!(
    jsonEncode({
      'alternates': [
        {'recognizedWords': texto, 'confidence': 0.9},
      ],
      'resultType': fin ? 2 : 0,
    }),
  );

  void fallar(String codigo) =>
      movil.onError!(jsonEncode({'errorMsg': codigo, 'permanent': true}));

  test('escucha en español, entrega el texto y termina una vez', () async {
    await empezar();
    expect(movil.idioma, 'es-ES');
    decir('dos', fin: false);
    decir('dos leches', fin: true);
    movil.onStatus!('done');
    movil.onStatus!('done');
    expect(oido, ['dos', 'dos leches']);
    expect(finales, [null]);
  });

  test('se puede dictar varias veces seguidas', () async {
    for (final frase in ['pan', 'leche']) {
      await empezar();
      decir(frase, fin: true);
      movil.onStatus!('done');
    }
    expect(oido, ['pan', 'leche']);
    expect(finales, [null, null]);
  });

  test('distingue los fallos', () async {
    movil.arranca = false;
    movil.permiso = false;
    await empezar();
    movil.permiso = true;
    await empezar();
    movil.arranca = true;
    for (final codigo in ['error_no_match', 'error_network', 'raro']) {
      await empezar();
      fallar(codigo);
      await pumpEventQueue();
    }
    movil.excepcion = PlatformException(code: 'recognizerNotAvailable');
    dictado = DictadoMovil(
      // ignore: invalid_use_of_visible_for_testing_member
      voz: SpeechToText.withMethodChannel(),
    );
    await empezar();
    expect(finales, [
      FalloVoz.sinPermiso,
      FalloVoz.noDisponible,
      FalloVoz.nadaOido,
      FalloVoz.sinConexion,
      FalloVoz.otro,
      FalloVoz.noDisponible,
    ]);
  });

  test('lo ya entendido se aprovecha aunque luego falle', () async {
    await empezar();
    decir('pan', fin: false);
    fallar('error_network');
    expect(finales, [null]);
  });

  test('al cancelar no llega nada más', () async {
    await empezar();
    await dictado.cancelar();
    decir('pan', fin: true);
    movil.onStatus!('done');
    expect(oido, isEmpty);
    expect(finales, isEmpty);
  });
}

class _Plataforma extends SpeechToTextPlatform {
  bool arranca = true;
  bool permiso = true;
  PlatformException? excepcion;
  String? idioma;

  @override
  Future<bool> hasPermission() async => permiso;

  @override
  Future<bool> initialize({
    dynamic debugLogging = false,
    List<SpeechConfigOption>? options,
  }) async {
    if (excepcion case final e?) throw e;
    return arranca;
  }

  @override
  Future<bool> listen({
    String? localeId,
    dynamic partialResults = true,
    dynamic onDevice = false,
    int listenMode = 0,
    dynamic sampleRate = 0,
    SpeechListenOptions? options,
  }) async {
    idioma = localeId ?? options?.localeId;
    return true;
  }

  @override
  Future<List<dynamic>> locales() async => [
    'en-US:English',
    'es-MX:Español',
    'es-ES:Español',
  ];

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}
