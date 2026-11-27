import '../value_objects/correo.dart';

enum EstadoVinculo { activo, revocado }

/// Autorización que un paciente da a un profesional de salud (por su correo).
/// Sin vínculo activo, el profesional no ve ningún dato del paciente.
class VinculoProfesional {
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

  final String id;
  final String pacienteId;
  final Correo correoProfesional;
  final String? nombre;
  final String? especialidad;
  final DateTime creadoEn;
  final EstadoVinculo estado;
  final DateTime? revocadoEn;

  /// El paciente permite que el profesional registre observaciones.
  final bool permiteObservaciones;

  bool get activo => estado == EstadoVinculo.activo;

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
