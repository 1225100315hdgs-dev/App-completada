/// Un logro que se calcula con los datos de la persona (no se guarda).
class Logro {
  const Logro({
    required this.titulo,
    required this.descripcion,
    required this.desbloqueado,
  });

  final String titulo;
  final String descripcion;
  final bool desbloqueado;
}
