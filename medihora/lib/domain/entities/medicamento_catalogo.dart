/// Medicamento del catálogo que administra el administrador.
/// Al registrar una medicina, el paciente puede elegirlo para no escribir el nombre.
class MedicamentoCatalogo {
  /// Crea [MedicamentoCatalogo] con los datos indicados.
  const MedicamentoCatalogo({
    required this.id,
    required this.nombre,
    required this.presentacion,
    this.descripcion,
    this.activo = true,
  });

  /// Identificador único de [MedicamentoCatalogo].
  final String id;
  /// Nombre que se muestra.
  final String nombre;

  /// Ej. "Tableta 500 mg", "Jarabe 120 ml".
  final String presentacion;
  /// Descripción breve de [MedicamentoCatalogo].
  final String? descripcion;
  /// Indica si está activo.
  final bool activo;

  /// Devuelve una copia con los campos indicados cambiados.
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
