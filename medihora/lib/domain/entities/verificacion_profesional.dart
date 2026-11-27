/// Datos profesionales y si el administrador revisó la cédula.
class VerificacionProfesional {
  const VerificacionProfesional({
    required this.profesionalId,
    this.cedula,
    this.especialidad,
    this.verificadaEn,
    this.verificadaPor,
  });

  final String profesionalId;
  final String? cedula;
  final String? especialidad;
  final DateTime? verificadaEn;
  final String? verificadaPor;

  bool get verificada => verificadaEn != null;
  bool get tieneCedula => (cedula ?? '').trim().isNotEmpty;

  static String? validarCedula(String cedula) {
    final c = cedula.trim();
    if (c.isEmpty) return 'Escribe tu cédula profesional.';
    if (!RegExp(r'^[A-Za-z0-9-]{5,20}$').hasMatch(c)) return 'La cédula solo lleva letras, números o guiones (5 a 20).';
    return null;
  }

  VerificacionProfesional copiarCon({String? cedula, String? especialidad}) => VerificacionProfesional(
        profesionalId: profesionalId,
        cedula: cedula ?? this.cedula,
        especialidad: especialidad ?? this.especialidad,
        // Si cambia la cédula, la verificación anterior ya no vale.
        verificadaEn: cedula != null && cedula != this.cedula ? null : verificadaEn,
        verificadaPor: cedula != null && cedula != this.cedula ? null : verificadaPor,
      );

  VerificacionProfesional verificar(String adminId, DateTime cuando, {bool si = true}) => VerificacionProfesional(
        profesionalId: profesionalId,
        cedula: cedula,
        especialidad: especialidad,
        verificadaEn: si ? cuando : null,
        verificadaPor: si ? adminId : null,
      );
}
