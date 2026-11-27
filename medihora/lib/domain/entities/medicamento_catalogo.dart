/// Medicamento del catálogo que administra el administrador.
/// Al registrar una medicina, el paciente puede elegirlo para no escribir el nombre.
class MedicamentoCatalogo {
  const MedicamentoCatalogo({
    required this.id,
    required this.nombre,
    required this.presentacion,
    this.descripcion,
    this.activo = true,
  });

  final String id;
  final String nombre;

  /// Ej. "Tableta 500 mg", "Jarabe 120 ml".
  final String presentacion;
  final String? descripcion;
  final bool activo;

  MedicamentoCatalogo copiarCon({
    String? nombre,
    String? presentacion,
    String? descripcion,
    bool? activo,
  }) =>
      MedicamentoCatalogo(
        id: id,
        nombre: nombre ?? this.nombre,
        presentacion: presentacion ?? this.presentacion,
        descripcion: descripcion ?? this.descripcion,
        activo: activo ?? this.activo,
      );
}
