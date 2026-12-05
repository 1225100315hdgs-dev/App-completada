/// Vista calculada: días seguidos con todas las tomas en "Tomada".
/// Se calcula a partir de TOMA, no se captura ni se guarda como tabla.
/// Corresponde a RACHA (vista) del modelo: id_usuario, dias_consecutivos, fecha_ultimo_dia_cumplido.
class Racha {
  /// Crea [Racha] con los datos indicados.
  const Racha({
    required this.dias,
    this.fechaUltimoDiaCumplido,
    this.usuarioId,
  });

  /// dias_consecutivos
  final int dias;

  /// fecha_ultimo_dia_cumplido
  final DateTime? fechaUltimoDiaCumplido;

  /// id_usuario (PK y FK en el modelo).
  final String? usuarioId;

  /// Vacía de [Racha].
  static const Racha vacia = Racha(dias: 0);
}
