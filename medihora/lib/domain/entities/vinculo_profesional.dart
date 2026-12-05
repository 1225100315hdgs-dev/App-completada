import '../value_objects/correo.dart';

/// Valores posibles de estado vínculo.
enum EstadoVinculo {
  /// Estado vínculo: activo.
  activo,
  /// Estado vínculo: revocado.
  revocado,
}

/// Autorización que un paciente da a un profesional de salud (por su correo).
/// Sin vínculo activo, el profesional no ve ningún dato del paciente.
class VinculoProfesional {
  /// Crea [VinculoProfesional] con los datos indicados.
  const VinculoProfesional({
    required this.id,
    required this.pacienteId,
    required this.correoProfesional,
    required this.creadoEn,
    this.nombre,
    this.especialidad,
    this.estado = EstadoVinculo.activo,
    this.revocadoEn,
    this.permiteObservaciones = true,
  });

  /// Identificador único de [VinculoProfesional].
  final String id;
  /// Identificador de paciente.
  final String pacienteId;
  /// Correo profesional de [VinculoProfesional].
  final Correo correoProfesional;
  /// Nombre que se muestra.
  final String? nombre;
  /// Especialidad de [VinculoProfesional].
  final String? especialidad;
  /// Fecha de creación.
  final DateTime creadoEn;
  /// Estado actual de [VinculoProfesional].
  final EstadoVinculo estado;
  /// Fecha y hora: revocado en.
  final DateTime? revocadoEn;

  /// El paciente permite que el profesional registre observaciones.
  final bool permiteObservaciones;

  /// Indica si está activo.
  bool get activo => estado == EstadoVinculo.activo;

  /// Revoca (operación de [VinculoProfesional]).
  VinculoProfesional revocar(DateTime en) => VinculoProfesional(
        id: id,
        pacienteId: pacienteId,
        correoProfesional: correoProfesional,
        creadoEn: creadoEn,
        nombre: nombre,
        especialidad: especialidad,
        estado: EstadoVinculo.revocado,
        revocadoEn: en,
        permiteObservaciones: permiteObservaciones,
      );
}
