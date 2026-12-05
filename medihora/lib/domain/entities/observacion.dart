/// Nota de un profesional de salud sobre el tratamiento de un paciente.
/// Es información registrada por una persona profesional; la app no genera
/// recomendaciones médicas.
class Observacion {
  /// Crea [Observacion] con los datos indicados.
  const Observacion({
    required this.id,
    required this.pacienteId,
    required this.profesionalId,
    required this.texto,
    required this.fecha,
    this.medicamentoId,
  });

  /// Identificador único de [Observacion].
  final String id;
  /// Identificador de paciente.
  final String pacienteId;
  /// Identificador de profesional.
  final String profesionalId;
  /// Identificador de medicamento.
  final String? medicamentoId;
  /// Texto que se muestra.
  final String texto;
  /// Fecha del registro.
  final DateTime fecha;
}
