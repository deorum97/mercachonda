/// Unidades en las que se puede pedir un producto.
///
/// [codigo] es lo que se guarda en la base de datos: no debe cambiar aunque se
/// cambie la etiqueta que ve el usuario.
enum Unidad {
  unidad('ud', 'ud.', 1),
  paquete('paquete', 'paq.', 1),
  kilo('kg', 'kg', 0.5),
  gramo('g', 'g', 100),
  litro('l', 'l', 0.5),
  mililitro('ml', 'ml', 100);

  const Unidad(this.codigo, this.etiqueta, this.paso);

  final String codigo;
  final String etiqueta;

  /// Cuánto suman o restan los botones − / +.
  final double paso;

  /// Un gramo o un mililitro no son cantidades útiles para empezar.
  double get cantidadInicial => paso > 1 ? paso : 1;

  /// Unidad en la que se pone el precio: un gramo se paga a precio de kilo.
  Unidad get base => switch (this) {
    gramo => kilo,
    mililitro => litro,
    _ => this,
  };

  /// Cuántas de esta unidad hacen una de [base].
  int get enBase => this == base ? 1 : 1000;

  static Unidad desdeCodigo(Object? codigo) =>
      values.firstWhere((u) => u.codigo == codigo, orElse: () => unidad);
}
