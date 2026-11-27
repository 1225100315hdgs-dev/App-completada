/// Cómo va hoy un paciente, de un vistazo (panel del cuidador).
enum EstadoSemaforo { verde, ambar, rojo, sinDatos }

extension EstadoSemaforoX on EstadoSemaforo {
  String get etiqueta {
    switch (this) {
      case EstadoSemaforo.verde:
        return 'Al día';
      case EstadoSemaforo.ambar:
        return 'Dosis por registrar';
      case EstadoSemaforo.rojo:
        return 'Dosis omitida';
      case EstadoSemaforo.sinDatos:
        return 'Sin dosis hoy';
    }
  }
}

/// Prioridad de seguimiento para el profesional, según el cumplimiento reciente.
/// Es una ayuda para ordenar la lista, no una valoración clínica.
enum NivelRiesgo { alto, medio, bajo, sinDatos }

extension NivelRiesgoX on NivelRiesgo {
  String get etiqueta {
    switch (this) {
      case NivelRiesgo.alto:
        return 'Requiere atención';
      case NivelRiesgo.medio:
        return 'Revisar';
      case NivelRiesgo.bajo:
        return 'Estable';
      case NivelRiesgo.sinDatos:
        return 'Sin datos';
    }
  }

  /// Para ordenar: primero los que requieren atención.
  int get orden => index;

  static NivelRiesgo desde({required int programadas, required double cumplimiento, required int omitidas}) {
    if (programadas == 0) return NivelRiesgo.sinDatos;
    if (cumplimiento < 60 || omitidas >= 3) return NivelRiesgo.alto;
    if (cumplimiento < 85 || omitidas > 0) return NivelRiesgo.medio;
    return NivelRiesgo.bajo;
  }
}
