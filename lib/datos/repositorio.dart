import '../modelo/articulo.dart';
import '../modelo/lista_compra.dart';
import '../modelo/producto.dart';

enum FalloCompartir implements Exception {
  codigoNoValido,
  caducado,
  sinConexion,
  otro,
}

/// Todo lo que las pantallas necesitan de los datos.
///
/// Es la frontera con Firebase: para pasar a un servidor propio se escribe otra
/// implementación de esta clase y las pantallas no cambian.
///
/// Sin cobertura, los cambios se ven al momento en los `Stream`, pero los
/// `Future` de escritura no terminan hasta que el servidor los confirma. Las
/// pantallas no deben esperarlos; solo usarlos para avisar de un error.
abstract interface class Repositorio {
  /// Listas de las que el usuario es miembro.
  Stream<List<ListaCompra>> listas();

  /// Emite `null` si la lista no existe, se ha borrado o ya no se es miembro.
  Stream<ListaCompra?> lista(String listaId);

  Future<void> crearLista(String id, String nombre);
  Future<void> renombrarLista(String listaId, String nombre);

  /// Borra la lista y todos sus artículos.
  Future<void> borrarLista(String listaId);

  /// Crea un código para entrar en la lista, que sustituye al anterior.
  /// [nombre] es como verán los demás al dueño.
  ///
  /// Como [unirse], necesita conexión: hay que esperarlo y lanza
  /// [FalloCompartir].
  Future<void> invitar(ListaCompra lista, String nombre);
  Future<void> anularInvitacion(ListaCompra lista);

  /// Entra en la lista de ese código y devuelve su id.
  Future<String> unirse(String codigo, String nombre);

  /// Cambia el nombre del usuario en las listas donde ya tiene uno.
  Future<void> cambiarNombre(String nombre);
  Future<void> salirDeLista(String listaId);

  /// Anula también la invitación, para que no pueda volver con ella.
  Future<void> quitarMiembro(ListaCompra lista, String miembro);

  /// Crea el grupo o, si ya existe, cambia su nombre y orden.
  Future<void> guardarGrupos(String listaId, List<Grupo> grupos);
  Future<void> borrarGrupo(String listaId, String grupoId);

  Stream<List<Articulo>> articulos(String listaId);

  /// Conserva el id y la fecha de cada artículo, para poder deshacer borrados.
  Future<void> crearArticulos(String listaId, List<Articulo> articulos);

  /// Guarda nombre, cantidad, unidad, grupo y precio. No toca `cogido`, para no pisar
  /// lo que otra persona haya marcado mientras tanto.
  Future<void> editarArticulo(String listaId, Articulo articulo);
  Future<void> marcarArticulos(String listaId, List<String> ids, bool cogido);
  Future<void> borrarArticulos(String listaId, List<String> ids);

  /// Productos usados antes por el usuario, indexados por `clave(nombre)`.
  Stream<Map<String, Producto>> productos();
  Future<void> recordarProducto(Producto producto);
}
