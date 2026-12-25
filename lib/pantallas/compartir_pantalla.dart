import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../datos/repositorio.dart';
import '../datos/sesion.dart';
import '../modelo/invitacion.dart';
import '../modelo/lista_compra.dart';
import 'comun.dart';

/// Quién está en la lista. El dueño invita y quita; los demás pueden salir.
class CompartirPantalla extends StatefulWidget {
  const CompartirPantalla({
    super.key,
    required this.repo,
    required this.usuario,
    required this.listaId,
  });

  final Repositorio repo;
  final Usuario usuario;
  final String listaId;

  @override
  State<CompartirPantalla> createState() => _CompartirPantallaState();
}

class _CompartirPantallaState extends State<CompartirPantalla> {
  late final _lista = widget.repo.lista(widget.listaId);

  /// Mientras se crea un código no se enseña ninguno: Firestore lo adelanta
  /// en el `Stream` antes de que el servidor lo acepte.
  var _creando = false;

  String get _yo => widget.usuario.id;

  Future<void> _invitar(ListaCompra lista) async {
    final nombre =
        lista.nombres[_yo] ??
        await pedirNombre(
          context,
          titulo: '¿Cómo te verán los demás?',
          ejemplo: 'Tu nombre',
          inicial: widget.usuario.nombre ?? '',
          maximo: ListaCompra.maximoNombreMiembro,
        );
    if (nombre == null || !mounted) return;
    final mensajes = ScaffoldMessenger.of(context);
    setState(() => _creando = true);
    try {
      await widget.repo.invitar(lista, nombre);
    } on FalloCompartir catch (fallo) {
      mensajes.showSnackBar(SnackBar(content: Text(textoDeFallo(fallo))));
    } finally {
      if (mounted) setState(() => _creando = false);
    }
  }

  void _enviar(ListaCompra lista, Invitacion invitacion) =>
      SharePlus.instance.share(
        ShareParams(
          text:
              'Te invito a mi lista de la compra "${lista.nombre}" en '
              'Mercachonda.\n\n'
              'En la app, toca "Unirme a una lista" y escribe este código: '
              '${invitacion.legible}\n\n'
              'Si aún no la tienes, descárgala aquí: '
              'https://github.com/deorum97/mercachonda/releases/latest',
        ),
      );

  Future<void> _copiar(Invitacion invitacion) async {
    final mensajes = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: invitacion.legible));
    mensajes.showSnackBar(const SnackBar(content: Text('Código copiado.')));
  }

  Future<void> _quitar(ListaCompra lista, String miembro) async {
    final seguro = await confirmar(
      context,
      titulo: '¿Quitar a ${lista.nombreDe(miembro)}?',
      texto:
          'Dejará de ver la lista. El código de invitación actual también '
          'dejará de valer.',
      accion: 'Quitar',
    );
    if (!seguro || !mounted) return;
    guardar(context, widget.repo.quitarMiembro(lista, miembro));
  }

  Future<void> _salir(ListaCompra lista) async {
    if (!await confirmarSalida(context, lista) || !mounted) return;
    guardar(context, widget.repo.salirDeLista(lista.id));
    Navigator.popUntil(context, (ruta) => ruta.isFirst);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Compartir')),
    body: StreamBuilder(
      stream: _lista,
      builder: (context, estado) {
        if (estado.hasError) return const Aviso.error();
        final lista = estado.data;
        if (lista == null) {
          return estado.connectionState == ConnectionState.waiting
              ? const Cargando()
              : const Aviso.sinAcceso();
        }
        final soyDueno = lista.duenoId == _yo;
        final titulo = Theme.of(context).textTheme.titleMedium;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (soyDueno) ...[
              Text('Invitar a alguien', style: titulo),
              const SizedBox(height: 8),
              ..._invitacion(lista),
              const SizedBox(height: 24),
            ],
            Text('En esta lista', style: titulo),
            for (final id in lista.miembros)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(
                  id == _yo
                      ? '${lista.nombres[_yo] ?? 'Tú'} (tú)'
                      : lista.nombreDe(id),
                ),
                subtitle: id == lista.duenoId
                    ? const Text('Creó la lista')
                    : null,
                trailing: soyDueno && id != _yo
                    ? IconButton(
                        onPressed: () => _quitar(lista, id),
                        tooltip: 'Quitar a ${lista.nombreDe(id)}',
                        icon: const Icon(Icons.person_remove_outlined),
                      )
                    : null,
              ),
            if (!soyDueno) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _salir(lista),
                icon: const Icon(Icons.logout),
                label: const Text('Salir de la lista'),
              ),
            ],
          ],
        );
      },
    ),
  );

  List<Widget> _invitacion(ListaCompra lista) {
    if (_creando) return const [LinearProgressIndicator()];
    final invitacion = lista.invitacion;
    if (invitacion == null || !invitacion.vigente) {
      return [
        const Text(
          'Crea un código y envíaselo. Quien entre podrá ver y cambiar los '
          'productos de esta lista, pero no las demás.',
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _invitar(lista),
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('Crear código'),
        ),
      ];
    }
    final caduca = invitacion.caduca;
    return [
      Center(
        child: SelectableText(
          invitacion.legible,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Vale para varias personas, hasta el ${caduca.day}/${caduca.month}.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: () => _enviar(lista, invitacion),
        icon: const Icon(Icons.share_outlined),
        label: const Text('Enviar invitación'),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          TextButton(
            onPressed: () => _copiar(invitacion),
            child: const Text('Copiar código'),
          ),
          TextButton(
            onPressed: () =>
                guardar(context, widget.repo.anularInvitacion(lista)),
            child: const Text('Anular código'),
          ),
        ],
      ),
    ];
  }
}

Future<bool> confirmarSalida(BuildContext context, ListaCompra lista) =>
    confirmar(
      context,
      titulo: '¿Salir de "${lista.nombre}"?',
      texto: 'Dejarás de verla. Para volver necesitarás otra invitación.',
      accion: 'Salir',
    );

String textoDeFallo(FalloCompartir fallo) => switch (fallo) {
  FalloCompartir.codigoNoValido =>
    'Ese código no existe o ya no vale. Pide otro.',
  FalloCompartir.caducado => 'Ese código ha caducado. Pide otro.',
  FalloCompartir.sinConexion => 'Hace falta conexión a internet.',
  FalloCompartir.otro => 'No se ha podido. Inténtalo de nuevo.',
};
