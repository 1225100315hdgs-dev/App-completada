/// Valores posibles de estado toma.
enum EstadoToma {
  /// Estado toma: pendiente.
  pendiente,
  /// Estado toma: tomada.
  tomada,
  /// Estado toma: omitida.
  omitida,
}

/// Quién o desde dónde se registró la dosis.
enum OrigenConfirmacion {
  /// Origen confirmación: notificación.
  notificacion,
  /// Origen confirmación: lista.
  lista,
  /// Origen confirmación: cuidador.
  cuidador,
}

/// Valores posibles de tipo recordatorio.
enum TipoRecordatorio {
  /// Tipo recordatorio: inicial.
  inicial,
  /// Tipo recordatorio: pospuesto.
  pospuesto,
}

/// Valores posibles de estado recordatorio.
enum EstadoRecordatorio {
  /// Estado recordatorio: programado.
  programado,
  /// Estado recordatorio: enviado.
  enviado,
  /// Estado recordatorio: atendido.
  atendido,
  /// Estado recordatorio: cancelado.
  cancelado,
}

/// Valores posibles de estado alerta.
enum EstadoAlerta {
  /// Estado alerta: pendiente.
  pendiente,
  /// Estado alerta: enviada.
  enviada,
  /// Estado alerta: fallida.
  fallida,
}

/// Causa de una alerta a cuidadores.
enum TipoAlerta {
  /// Tipo alerta: sin confirmar.
  sinConfirmar,
  /// Tipo alerta: omitida.
  omitida,
}

/// Funciones auxiliares de [TipoAlerta].
extension TipoAlertaX on TipoAlerta {
  /// Texto que se muestra para este valor.
  String get etiqueta =>
      this == TipoAlerta.omitida ? 'Toma omitida' : 'Toma sin confirmar';
}

/// Funciones auxiliares de [EstadoAlerta].
extension EstadoAlertaX on EstadoAlerta {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case EstadoAlerta.pendiente:
        return 'Pendiente';
      case EstadoAlerta.enviada:
        return 'Enviada';
      case EstadoAlerta.fallida:
        return 'Fallida';
    }
  }
}

/// Momento del día de una comida. Las tres primeras son las comidas principales.
enum TipoComida {
  /// Tipo comida: desayuno.
  desayuno,
  /// Tipo comida: comida.
  comida,
  /// Tipo comida: cena.
  cena,
  /// Tipo comida: colacion.
  colacion,
}

/// Funciones auxiliares de [TipoComida].
extension TipoComidaX on TipoComida {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case TipoComida.desayuno:
        return 'Desayuno';
      case TipoComida.comida:
        return 'Comida';
      case TipoComida.cena:
        return 'Cena';
      case TipoComida.colacion:
        return 'Colación';
    }
  }

  /// Indica si es principal.
  bool get esPrincipal => this != TipoComida.colacion;

  /// Tipo que se sugiere según la hora del día.
  static TipoComida sugeridoPara(DateTime hora) {
    final h = hora.hour;
    if (h < 11) return TipoComida.desayuno;
    if (h < 17) return TipoComida.comida;
    if (h < 22) return TipoComida.cena;
    return TipoComida.colacion;
  }
}

/// Valores posibles de indicación alimento.
enum IndicacionAlimento {
  /// Indicación alimento: antes de comer.
  antesDeComer,
  /// Indicación alimento: despues de comer.
  despuesDeComer,
  /// Indicación alimento: indistinto.
  indistinto,
}

/// Cómo se comunicó el cuidador con la persona después de una alerta.
enum MedioContacto {
  /// Medio contacto: llamada.
  llamada,
  /// Medio contacto: mensaje.
  mensaje,
  /// Medio contacto: visita.
  visita,
}

/// Funciones auxiliares de [MedioContacto].
extension MedioContactoX on MedioContacto {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case MedioContacto.llamada:
        return 'Llamada';
      case MedioContacto.mensaje:
        return 'Mensaje';
      case MedioContacto.visita:
        return 'Visita';
    }
  }
}

/// Funciones auxiliares de [IndicacionAlimento].
extension IndicacionAlimentoX on IndicacionAlimento {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case IndicacionAlimento.antesDeComer:
        return 'Antes de comer';
      case IndicacionAlimento.despuesDeComer:
        return 'Después de comer';
      case IndicacionAlimento.indistinto:
        return 'Con o sin alimentos';
    }
  }
}

/// Funciones auxiliares de [OrigenConfirmacion].
extension OrigenConfirmacionX on OrigenConfirmacion {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case OrigenConfirmacion.notificacion:
        return 'Desde el aviso';
      case OrigenConfirmacion.lista:
        return 'Desde la lista';
      case OrigenConfirmacion.cuidador:
        return 'Registrada por un cuidador';
    }
  }
}

/// Funciones auxiliares de [TipoRecordatorio].
extension TipoRecordatorioX on TipoRecordatorio {
  /// Texto que se muestra para este valor.
  String get etiqueta =>
      this == TipoRecordatorio.inicial ? 'Aviso' : 'Aviso pospuesto';
}

/// Funciones auxiliares de [EstadoRecordatorio].
extension EstadoRecordatorioX on EstadoRecordatorio {
  /// Texto que se muestra para este valor.
  String get etiqueta {
    switch (this) {
      case EstadoRecordatorio.programado:
        return 'Programado';
      case EstadoRecordatorio.enviado:
        return 'Enviado';
      case EstadoRecordatorio.atendido:
        return 'Atendido';
      case EstadoRecordatorio.cancelado:
        return 'Cancelado';
    }
  }
}
