import '../value_objects/estados.dart';

/// Un registro de comida: qué comió la persona, de qué tipo y a qué hora.
/// Sirve para llevar el control de alimentación que algunos tratamientos piden.
class RegistroComida {
  const RegistroComida({
    required this.id,
    required this.usuarioId,
    required this.fechaHora,
    required this.tipo,
    required this.descripcion,
  });

  final String id;
  final String usuarioId;
  final DateTime fechaHora;
  final TipoComida tipo;
  final String descripcion;
}
