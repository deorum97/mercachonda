import 'package:material_ui/material_ui.dart';

import '../logica/texto.dart';

class Cargando extends StatelessWidget {
  const Cargando({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// Mensaje centrado para pantallas vacías o con error.
class Aviso extends StatelessWidget {
  const Aviso({
    super.key,
    required this.icono,
    required this.titulo,
    required this.texto,
    this.accion,
  });

  const Aviso.error({super.key})
    : icono = Icons.error_outline,
      titulo = 'No se han podido cargar los datos',
      texto = 'Vuelve atrás e inténtalo de nuevo.',
      accion = null;

  const Aviso.sinAcceso({super.key})
    : icono = Icons.delete_outline,
      titulo = 'Ya no puedes ver esta lista',
      texto = 'La han borrado o ya no la comparten contigo.',
      accion = null;

  final IconData icono;
  final String titulo;
  final String texto;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 56, color: tema.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              titulo,
              style: tema.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(texto, textAlign: TextAlign.center),
            if (accion case final accion?) ...[
              const SizedBox(height: 24),
              accion,
            ],
          ],
        ),
      ),
    );
  }
}

/// Lanza un cambio sin esperarlo (sin cobertura no terminaría) y avisa si el
/// servidor lo rechaza.
void guardar(BuildContext context, Future<void> cambio) {
  final mensajes = ScaffoldMessenger.of(context);
  cambio.catchError((Object _) {
    if (!mensajes.mounted) return;
    mensajes.showSnackBar(
      const SnackBar(content: Text('No se ha podido guardar el cambio.')),
    );
  });
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  required String accion,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(accion),
          ),
        ],
      ),
    ) ??
    false;

/// Pide un nombre. Devuelve `null` si se cancela; nunca un texto vacío.
Future<String?> pedirNombre(
  BuildContext context, {
  required String titulo,
  required String ejemplo,
  String inicial = '',
  int maximo = 60,
}) => showDialog<String>(
  context: context,
  builder: (_) => _DialogoNombre(titulo, ejemplo, inicial, maximo),
);

class _DialogoNombre extends StatefulWidget {
  const _DialogoNombre(this.titulo, this.ejemplo, this.inicial, this.maximo);

  final String titulo;
  final String ejemplo;
  final String inicial;
  final int maximo;

  @override
  State<_DialogoNombre> createState() => _DialogoNombreState();
}

class _DialogoNombreState extends State<_DialogoNombre> {
  late final _texto = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _aceptar() {
    final nombre = limpiar(_texto.text);
    if (nombre.isNotEmpty) Navigator.pop(context, nombre);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.titulo),
    content: TextField(
      controller: _texto,
      autofocus: true,
      maxLength: widget.maximo,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(hintText: widget.ejemplo),
      onSubmitted: (_) => _aceptar(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _aceptar, child: const Text('Guardar')),
    ],
  );
}
