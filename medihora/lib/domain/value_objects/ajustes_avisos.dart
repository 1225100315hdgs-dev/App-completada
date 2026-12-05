/// Cuándo se avisa a los cuidadores. Es una regla por persona.
class AjustesAvisos {
  /// Crea [AjustesAvisos] con los datos indicados.
  const AjustesAvisos({
    this.avisarSiOmitida = true,
    this.avisarSiSinConfirmar = false,
  });

  /// Minutos después de la hora programada en que una toma que sigue sin
  /// confirmar se considera "sin confirmar" (antes de omitirse a los 30).
  static const int minutosSinConfirmar = 15;

  /// Avisar cuando la toma se omite (no se confirmó a tiempo o se omitió a mano).
  final bool avisarSiOmitida;

  /// Avisar cuando la toma lleva [minutosSinConfirmar] minutos sin confirmar.
  final bool avisarSiSinConfirmar;

  /// Devuelve una copia con los campos indicados cambiados.
  AjustesAvisos copiarCon({bool? avisarSiOmitida, bool? avisarSiSinConfirmar}) {
    return AjustesAvisos(
      avisarSiOmitida: avisarSiOmitida ?? this.avisarSiOmitida,
      avisarSiSinConfirmar: avisarSiSinConfirmar ?? this.avisarSiSinConfirmar,
    );
  }
}
