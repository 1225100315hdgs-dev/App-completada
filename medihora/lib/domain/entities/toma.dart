import '../value_objects/estados.dart';

/// Una ocurrencia concreta de un medicamento en una fecha y hora.
/// Es lo que se ve en "Mis medicinas" con su estado.
class Toma {
  /// Crea [Toma] con los datos indicados.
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

  /// Identificador único de [Toma].
  final String id;
  /// Identificador de medicamento.
  final String medicamentoId;
  /// Fecha hora programada.
  final DateTime fechaHoraProgramada;
  /// Estado actual de [Toma].
  final EstadoToma estado;
  /// Fecha hora confirmación.
  final DateTime? fechaHoraConfirmacion;
  /// Origen confirmación de [Toma].
  final OrigenConfirmacion? origenConfirmacion;

  /// Si la toma se corrigió, el estado que tenía antes (el registro anterior se conserva).
  final EstadoToma? estadoAnterior;
  /// Fecha hora corrección.
  final DateTime? fechaHoraCorreccion;

  /// Indica si está corregida.
  bool get corregida => estadoAnterior != null;

  /// Devuelve una copia con los campos indicados cambiados.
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
