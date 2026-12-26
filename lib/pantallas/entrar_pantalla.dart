import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../datos/sesion.dart';

/// Entrar o crear una cuenta, con correo o con Google.
///
/// No navega al terminar: quien la muestra escucha los cambios de sesión.
class EntrarPantalla extends StatefulWidget {
  const EntrarPantalla({
    super.key,
    required this.sesion,
    required this.invitacion,
  });

  final Sesion sesion;

  /// Código de una invitación que espera a que se entre.
  final ValueListenable<String?> invitacion;

  @override
  State<EntrarPantalla> createState() => _EntrarPantallaState();
}

class _EntrarPantallaState extends State<EntrarPantalla> {
  static const _minimoClave = 8;

  final _formulario = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  var _creando = false;
  var _claveVisible = false;
  var _ocupado = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _clave.dispose();
    super.dispose();
  }

  /// Devuelve si ha ido bien.
  Future<bool> _hacer(Future<void> Function() accion) async {
    setState(() {
      _ocupado = true;
      _error = null;
    });
    FalloSesion? fallo;
    try {
      await accion();
    } on FalloSesion catch (error) {
      fallo = error;
    }
    if (mounted) {
      setState(() {
        _ocupado = false;
        _error = fallo == null ? null : _explicar(fallo);
      });
    }
    return fallo == null;
  }

  Future<void> _enviar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    final correo = _correo.text.trim();
    final bien = await _hacer(
      () => _creando
          ? widget.sesion.crearCuenta(correo, _clave.text)
          : widget.sesion.entrar(correo, _clave.text),
    );
    // Ofrece guardar la contraseña en el móvil.
    if (bien) TextInput.finishAutofillContext();
  }

  Future<void> _recuperar() async {
    final correo = _correo.text.trim();
    if (_validarCorreo(correo) case final problema?) {
      setState(() => _error = '$problema para recuperar la contraseña.');
      return;
    }
    final mensajes = ScaffoldMessenger.of(context);
    if (await _hacer(() => widget.sesion.recuperarClave(correo))) {
      mensajes.showSnackBar(
        SnackBar(
          content: Text(
            'Si $correo tiene cuenta, le llegará un correo para elegir otra '
            'contraseña. Mira también en spam.',
          ),
          duration: const Duration(seconds: 8),
        ),
      );
    }
  }

  static String? _validarCorreo(String? texto) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((texto ?? '').trim())
      ? null
      : 'Escribe un correo válido';

  String? _validarClave(String? texto) {
    final clave = texto ?? '';
    if (clave.isEmpty) return 'Escribe la contraseña';
    // Al entrar no se comprueba: lo decide el servidor.
    if (_creando && clave.length < _minimoClave) {
      return 'Usa al menos $_minimoClave caracteres';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formulario,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Image.asset(
                        'imagenes/icono.png',
                        height: 96,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Mercachonda',
                        style: tema.textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      ValueListenableBuilder(
                        valueListenable: widget.invitacion,
                        builder: (context, codigo, _) => codigo == null
                            ? const SizedBox(height: 32)
                            : const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Text(
                                  'Te invitan a una lista. Entra o crea una '
                                  'cuenta para verla.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                      ),
                      TextFormField(
                        key: const ValueKey('correo'),
                        controller: _correo,
                        enabled: !_ocupado,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        validator: _validarCorreo,
                        decoration: const InputDecoration(
                          labelText: 'Correo',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const ValueKey('clave'),
                        controller: _clave,
                        enabled: !_ocupado,
                        obscureText: !_claveVisible,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        autofillHints: [
                          _creando
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        validator: _validarClave,
                        onFieldSubmitted: (_) => _enviar(),
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: _claveVisible
                                ? 'Ocultar contraseña'
                                : 'Ver contraseña',
                            onPressed: () =>
                                setState(() => _claveVisible = !_claveVisible),
                            icon: Icon(
                              _claveVisible
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                      ),
                      if (_error case final error?)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: Text(
                            error,
                            style: TextStyle(color: tema.colorScheme.error),
                          ),
                        ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _ocupado ? null : _enviar,
                        child: Text(
                          _ocupado
                              ? 'Un momento...'
                              : _creando
                              ? 'Crear cuenta'
                              : 'Entrar',
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _ocupado
                            ? null
                            : () => _hacer(widget.sesion.entrarConGoogle),
                        child: const Text('Continuar con Google'),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: _ocupado
                            ? null
                            : () => setState(() {
                                _creando = !_creando;
                                _error = null;
                              }),
                        child: Text(
                          _creando
                              ? 'Ya tengo cuenta'
                              : 'No tengo cuenta: crear una',
                        ),
                      ),
                      if (!_creando)
                        TextButton(
                          onPressed: _ocupado ? null : _recuperar,
                          child: const Text('He olvidado la contraseña'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _explicar(FalloSesion fallo) => switch (fallo) {
    FalloSesion.datosIncorrectos =>
      'El correo o la contraseña no son correctos. Si te registraste con '
          'Google, usa ese botón.',
    FalloSesion.correoNoValido => 'Ese correo no es válido.',
    FalloSesion.correoEnUso =>
      'Ya hay una cuenta con ese correo. Entra con tu contraseña o con Google.',
    FalloSesion.claveDebil =>
      'Esa contraseña es demasiado fácil. Prueba con una más larga.',
    FalloSesion.demasiadosIntentos =>
      'Demasiados intentos. Espera unos minutos o recupera la contraseña.',
    FalloSesion.sinConexion => 'Hace falta internet para entrar.',
    FalloSesion.cuentaDesactivada => 'Esta cuenta está desactivada.',
    FalloSesion.otro => 'No se ha podido entrar. Inténtalo otra vez.',
  };
}
