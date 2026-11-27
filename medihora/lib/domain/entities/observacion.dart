/// Nota de un profesional de salud sobre el tratamiento de un paciente.
/// Es información registrada por una persona profesional; la app no genera
/// recomendaciones médicas.
class Observacion {
  const Observacion({
    required this.id,
    required this.pacienteId,
    required this.profesionalId,
    required this.texto,
    required this.fecha,
    this.medicamentoId,
  });

  final String id;
  final String pacienteId;
  final String profesionalId;
  final String? medicamentoId;
  final String texto;
  final DateTime fecha;
}
