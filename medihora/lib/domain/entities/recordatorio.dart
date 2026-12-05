import '../value_objects/estados.dart';

/// Aviso ligado a una Toma. Incluye los reenvíos por "Posponer".
class Recordatorio {
  /// Crea [Recordatorio] con los datos indicados.
  const Recordatorio({
    required this.id,
    required this.tomaId,
    required this.fechaHoraProgramada,
    required this.tipo,
    required this.estado,
  });

  /// Identificador único de [Recordatorio].
  final String id;
  /// Identificador de toma.
  final String tomaId;
  /// Fecha hora programada.
  final DateTime fechaHoraProgramada;
  /// Tipo o categoría.
  final TipoRecordatorio tipo;
  /// Estado actual de [Recordatorio].
  final EstadoRecordatorio estado;

  /// Devuelve una copia con los campos indicados cambiados.
  Recordatorio copyWith({EstadoRecordatorio? estado}) {
    return Recordatorio(
      id: id,
      tomaId: tomaId,
      fechaHoraProgramada: fechaHoraProgramada,
      tipo: tipo,
      estado: estado ?? this.estado,
    );
  }
}
