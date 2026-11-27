/// Vista calculada que alimenta el Historial (no es una entidad).
/// Corresponde a RESUMEN_DIARIO (vista): id_usuario, fecha, tomas_programadas,
/// tomas_tomadas y porcentaje_cumplimiento.
class ResumenDiario {
  const ResumenDiario({
    required this.fecha,
    required this.programadas,
    required this.tomadas,
    required this.omitidas,
    this.usuarioId,
  });

  /// id_usuario (PK y FK en el modelo).
  final String? usuarioId;

  final DateTime fecha;
  final int programadas;
  final int tomadas;
  final int omitidas;

  /// porcentaje_cumplimiento (0 a 100).
  double get porcentaje => programadas == 0 ? 0 : tomadas * 100 / programadas;

  /// RN-20: un día está cumplido si todas sus tomas están en "Tomada".
  bool get cumplido => programadas > 0 && tomadas == programadas;

  bool get tieneOmitidas => omitidas > 0;
}
