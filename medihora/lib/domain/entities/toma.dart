import '../value_objects/estados.dart';

/// Una ocurrencia concreta de un medicamento en una fecha y hora.
/// Es lo que se ve en "Mis medicinas" con su estado.
class Toma {
  const Toma({
    required this.id,
    required this.medicamentoId,
    required this.fechaHoraProgramada,
    required this.estado,
    this.fechaHoraConfirmacion,
    this.origenConfirmacion,
    this.estadoAnterior,
    this.fechaHoraCorreccion,
  });

  final String id;
  final String medicamentoId;
  final DateTime fechaHoraProgramada;
  final EstadoToma estado;
  final DateTime? fechaHoraConfirmacion;
  final OrigenConfirmacion? origenConfirmacion;

  /// Si la toma se corrigió, el estado que tenía antes (el registro anterior se conserva).
  final EstadoToma? estadoAnterior;
  final DateTime? fechaHoraCorreccion;

  bool get corregida => estadoAnterior != null;

  Toma copyWith({
    EstadoToma? estado,
    DateTime? fechaHoraConfirmacion,
    OrigenConfirmacion? origenConfirmacion,
    EstadoToma? estadoAnterior,
    DateTime? fechaHoraCorreccion,
  }) {
    return Toma(
      id: id,
      medicamentoId: medicamentoId,
      fechaHoraProgramada: fechaHoraProgramada,
      estado: estado ?? this.estado,
      fechaHoraConfirmacion: fechaHoraConfirmacion ?? this.fechaHoraConfirmacion,
      origenConfirmacion: origenConfirmacion ?? this.origenConfirmacion,
      estadoAnterior: estadoAnterior ?? this.estadoAnterior,
      fechaHoraCorreccion: fechaHoraCorreccion ?? this.fechaHoraCorreccion,
    );
  }
}
