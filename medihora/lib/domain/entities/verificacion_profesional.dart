/// Datos profesionales y si el administrador revisó la cédula.
class VerificacionProfesional {
  /// Crea [VerificacionProfesional] con los datos indicados.
  const VerificacionProfesional({
    required this.profesionalId,
    this.cedula,
    this.especialidad,
    this.verificadaEn,
    this.verificadaPor,
  });

  /// Identificador de profesional.
  final String profesionalId;
  /// Cédula de [VerificacionProfesional].
  final String? cedula;
  /// Especialidad de [VerificacionProfesional].
  final String? especialidad;
  /// Fecha y hora: verificada en.
  final DateTime? verificadaEn;
  /// Verificada por de [VerificacionProfesional].
  final String? verificadaPor;

  /// Indica si está verificada.
  bool get verificada => verificadaEn != null;
  /// Indica si tiene cédula.
  bool get tieneCedula => (cedula ?? '').trim().isNotEmpty;

  /// Valida cédula (operación de [VerificacionProfesional]).
  static String? validarCedula(String cedula) {
    final c = cedula.trim();
    if (c.isEmpty) return 'Escribe tu cédula profesional.';
    if (!RegExp(r'^[A-Za-z0-9-]{5,20}$').hasMatch(c)) return 'La cédula solo lleva letras, números o guiones (5 a 20).';
    return null;
  }

  /// Devuelve una copia con los campos indicados cambiados.
  VerificacionProfesional copiarCon({String? cedula, String? especialidad}) => VerificacionProfesional(
        profesionalId: profesionalId,
        cedula: cedula ?? this.cedula,
        especialidad: especialidad ?? this.especialidad,
        // Si cambia la cédula, la verificación anterior ya no vale.
        verificadaEn: cedula != null && cedula != this.cedula ? null : verificadaEn,
        verificadaPor: cedula != null && cedula != this.cedula ? null : verificadaPor,
      );

  /// Verifica (operación de [VerificacionProfesional]).
  VerificacionProfesional verificar(String adminId, DateTime cuando, {bool si = true}) => VerificacionProfesional(
        profesionalId: profesionalId,
        cedula: cedula,
        especialidad: especialidad,
        verificadaEn: si ? cuando : null,
        verificadaPor: si ? adminId : null,
      );
}
