enum EstadoToma { pendiente, tomada, omitida }

/// Quién o desde dónde se registró la dosis.
enum OrigenConfirmacion { notificacion, lista, cuidador }

enum TipoRecordatorio { inicial, pospuesto }

enum EstadoRecordatorio { programado, enviado, atendido, cancelado }

enum EstadoAlerta { pendiente, enviada, fallida }

/// Causa de una alerta a cuidadores.
enum TipoAlerta { sinConfirmar, omitida }

extension TipoAlertaX on TipoAlerta {
  String get etiqueta =>
      this == TipoAlerta.omitida ? 'Toma omitida' : 'Toma sin confirmar';
}

extension EstadoAlertaX on EstadoAlerta {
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
enum TipoComida { desayuno, comida, cena, colacion }

extension TipoComidaX on TipoComida {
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

enum IndicacionAlimento { antesDeComer, despuesDeComer, indistinto }

/// Cómo se comunicó el cuidador con la persona después de una alerta.
enum MedioContacto { llamada, mensaje, visita }

extension MedioContactoX on MedioContacto {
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

extension IndicacionAlimentoX on IndicacionAlimento {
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

extension OrigenConfirmacionX on OrigenConfirmacion {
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

extension TipoRecordatorioX on TipoRecordatorio {
  String get etiqueta =>
      this == TipoRecordatorio.inicial ? 'Aviso' : 'Aviso pospuesto';
}

extension EstadoRecordatorioX on EstadoRecordatorio {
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
