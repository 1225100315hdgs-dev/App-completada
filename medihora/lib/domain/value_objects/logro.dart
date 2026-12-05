/// Un logro que se calcula con los datos de la persona (no se guarda).
class Logro {
  /// Crea [Logro] con los datos indicados.
  const Logro({
    required this.titulo,
    required this.descripcion,
    required this.desbloqueado,
  });

  /// Título que se muestra.
  final String titulo;
  /// Descripción breve de [Logro].
  final String descripcion;
  /// Indica si está desbloqueado.
  final bool desbloqueado;
}
