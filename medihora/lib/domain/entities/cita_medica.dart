/// Cita con el médico u otro profesional. El paciente la registra y recibe un
/// recordatorio el día anterior y unas horas antes.
class CitaMedica {
  /// Crea [CitaMedica] con los datos indicados.
  const CitaMedica({
    required this.id,
    required this.pacienteId,
    required this.fecha,
    required this.motivo,
    this.profesional,
    this.lugar,
    this.notas,
    this.creadoPorId,
  });

  /// Identificador único de [CitaMedica].
  final String id;
  /// Identificador de paciente.
  final String pacienteId;
  /// Fecha del registro.
  final DateTime fecha;

  /// Por ejemplo "Control de presión" o "Laboratorio".
  final String motivo;

  /// Nombre del médico o especialidad (texto libre).
  final String? profesional;
  /// Lugar de [CitaMedica].
  final String? lugar;
  /// Notas opcionales de [CitaMedica].
  final String? notas;
  /// Identificador de creado por.
  final String? creadoPorId;

  /// Indica si es futura.
  bool esFutura(DateTime ahora) => fecha.isAfter(ahora);

  /// Valida los campos. Devuelve el mensaje de error o null.
  String? validar() {
    final m = motivo.trim();
    if (m.length < 2) return 'Escribe el motivo de la cita.';
    if (m.length > 120) return 'El motivo es demasiado largo (máximo 120).';
    if ((profesional ?? '').length > 80) return 'El nombre del profesional es demasiado largo.';
    if ((lugar ?? '').length > 120) return 'El lugar es demasiado largo.';
    if ((notas ?? '').length > 500) return 'Las notas son demasiado largas (máximo 500).';
    return null;
  }

  /// Devuelve una copia con los campos indicados cambiados.
  CitaMedica copiarCon({DateTime? fecha, String? motivo, String? profesional, String? lugar, String? notas}) =>
      CitaMedica(
        id: id,
        pacienteId: pacienteId,
        fecha: fecha ?? this.fecha,
        motivo: motivo ?? this.motivo,
        profesional: profesional ?? this.profesional,
        lugar: lugar ?? this.lugar,
        notas: notas ?? this.notas,
        creadoPorId: creadoPorId,
      );
}
