import '../value_objects/estados.dart';

/// Aviso a un cuidador cuando una toma no se confirma.
/// Resuelve la relación N a M entre Toma y Cuidador.
/// Cuando el cuidador tiene cuenta, registra aquí cómo atendió la alerta.
class AlertaCuidador {
  /// Crea [AlertaCuidador] con los datos indicados.
  const AlertaCuidador({
    required this.id,
    required this.tomaId,
    required this.cuidadorId,
    required this.fechaHoraEnvio,
    required this.estado,
    this.tipo = TipoAlerta.omitida,
    this.atendidaEn,
    this.medio,
    this.nota,
  });

  /// Identificador único de [AlertaCuidador].
  final String id;
  /// Identificador de toma.
  final String tomaId;
  /// Identificador de cuidador.
  final String cuidadorId;
  /// Fecha hora envio.
  final DateTime fechaHoraEnvio;
  /// Estado actual de [AlertaCuidador].
  final EstadoAlerta estado;

  /// Causa del envío: toma sin confirmar u omitida.
  final TipoAlerta tipo;

  /// Cuándo el cuidador registró que ya se comunicó con la persona.
  final DateTime? atendidaEn;
  /// Medio de [AlertaCuidador].
  final MedioContacto? medio;
  /// Nota de [AlertaCuidador].
  final String? nota;

  /// Indica si está atendida.
  bool get atendida => atendidaEn != null;

  /// Devuelve una copia con los campos indicados cambiados.
  AlertaCuidador copyWith({
    EstadoAlerta? estado,
    DateTime? atendidaEn,
    MedioContacto? medio,
    String? nota,
  }) {
    return AlertaCuidador(
      id: id,
      tomaId: tomaId,
      cuidadorId: cuidadorId,
      fechaHoraEnvio: fechaHoraEnvio,
      estado: estado ?? this.estado,
      tipo: tipo,
      atendidaEn: atendidaEn ?? this.atendidaEn,
      medio: medio ?? this.medio,
      nota: nota ?? this.nota,
    );
  }
}
