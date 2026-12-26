import 'package:material_ui/material_ui.dart';

import '../datos/repositorio.dart';
import '../logica/texto.dart';
import '../modelo/invitacion.dart';
import '../modelo/lista_compra.dart';
import 'compartir_pantalla.dart';

/// Pide el código de invitación. Se cierra con la lista y el nombre al entrar.
class UnirseDialogo extends StatefulWidget {
  const UnirseDialogo({
    super.key,
    required this.repo,
    required this.nombre,
    required this.preguntarNombre,
    this.codigo,
  });

  final Repositorio repo;

  /// Si se llega con un enlace, que ya lo trae.
  final String? codigo;

  /// El del perfil. Si hay que preguntarlo, es la propuesta.
  final String nombre;
  final bool preguntarNombre;

  @override
  State<UnirseDialogo> createState() => _UnirseDialogoState();
}

class _UnirseDialogoState extends State<UnirseDialogo> {
  late final _codigo = TextEditingController(text: widget.codigo);
  late final _nombre = TextEditingController(text: widget.nombre);
  var _ocupado = false;
  String? _error;

  @override
  void dispose() {
    _codigo.dispose();
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final codigo = Invitacion.leerCodigo(_codigo.text);
    final nombre = limpiar(_nombre.text);
    if (codigo == null || nombre.isEmpty) {
      setState(
        () => _error = codigo == null
            ? 'El código tiene 8 letras y números, como ABCD-2345.'
            : 'Escribe tu nombre.',
      );
      return;
    }
    setState(() {
      _ocupado = true;
      _error = null;
    });
    try {
      final listaId = await widget.repo.unirse(codigo, nombre);
      if (mounted) {
        Navigator.pop(context, (listaId: listaId, nombre: nombre));
      }
    } on FalloCompartir catch (fallo) {
      if (!mounted) return;
      setState(() {
        _ocupado = false;
        _error = textoDeFallo(fallo);
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.codigo == null ? 'Unirme a una lista' : 'Te invitan a una lista',
    ),
    scrollable: true,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.codigo == null) ...[
          TextField(
            key: const ValueKey('codigo'),
            controller: _codigo,
            autofocus: true,
            autocorrect: false,
            enabled: !_ocupado,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Código de invitación',
              hintText: 'ABCD-2345',
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (widget.preguntarNombre)
          TextField(
            key: const ValueKey('nombre'),
            controller: _nombre,
            enabled: !_ocupado,
            maxLength: ListaCompra.maximoNombreMiembro,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Tu nombre, para los demás',
            ),
            onSubmitted: (_) => _entrar(),
          )
        else
          Text('Te verán como "${widget.nombre}".'),
        if (_error case final error?) ...[
          const SizedBox(height: 8),
          Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: _ocupado ? null : _entrar,
        child: Text(_ocupado ? 'Entrando...' : 'Entrar'),
      ),
    ],
  );
}
