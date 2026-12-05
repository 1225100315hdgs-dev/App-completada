import '../value_objects/estados.dart';

/// Un registro de comida: qué comió la persona, de qué tipo y a qué hora.
/// Sirve para llevar el control de alimentación que algunos tratamientos piden.
class RegistroComida {
  /// Crea [RegistroComida] con los datos indicados.
  const RegistroComida({
    required this.id,
    required this.usuarioId,
    required this.fechaHora,
    required this.tipo,
    required this.descripcion,
  });

  /// Identificador único de [RegistroComida].
  final String id;
  /// Identificador de usuario.
  final String usuarioId;
  /// Fecha y hora.
  final DateTime fechaHora;
  /// Tipo o categoría.
  final TipoComida tipo;
  /// Descripción breve de [RegistroComida].
  final String descripcion;
}
